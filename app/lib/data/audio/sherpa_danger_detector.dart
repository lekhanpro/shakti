import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:record/record.dart';

import '../../core/result.dart';
import '../../domain/entities/danger_listener.dart';
import '../../domain/services/danger_detector.dart';
import 'danger_worker.dart';
import 'model_installer.dart';

/// [DangerDetector] backed by sherpa-onnx (keyword spotting + CED audio
/// tagging) in a background isolate, fed by a 16 kHz mono PCM stream from
/// the `record` plugin.
///
/// Privacy: audio exists only as in-memory buffers passed to the isolate.
/// Nothing is written to storage and nothing touches the network.
class SherpaDangerDetector implements DangerDetector {
  SherpaDangerDetector({
    DangerModelInstaller? installer,
    AudioRecorder Function()? recorder,
    DateTime Function()? now,
  })  : _installer = installer ?? DangerModelInstaller(),
        _newRecorder = recorder ?? AudioRecorder.new,
        _now = now ?? DateTime.now;

  final DangerModelInstaller _installer;
  final AudioRecorder Function() _newRecorder;
  final DateTime Function() _now;

  final _signals = StreamController<DangerSignal>.broadcast();
  final _levels = StreamController<double>.broadcast();

  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _audioSub;
  Isolate? _isolate;
  ReceivePort? _inbox;
  SendPort? _worker;
  bool _running = false;

  /// Serialises start/stop so a quick toggle never leaves the mic open.
  Future<void> _chain = Future.value();

  @override
  bool get isRunning => _running;

  @override
  Stream<DangerSignal> get signals => _signals.stream;

  @override
  Stream<double> get levels => _levels.stream;

  @override
  Future<Result<void>> start(DangerDetectorOptions options, {bool requestPermission = false}) {
    final done = Completer<Result<void>>();
    _chain = _chain.then((_) async {
      await _stopNow();
      done.complete(await _startNow(options, requestPermission));
    }).catchError((Object e) {
      if (!done.isCompleted) done.complete(Err('Listener could not start', e));
    });
    return done.future;
  }

  @override
  Future<void> stop() {
    _chain = _chain.then((_) => _stopNow()).catchError((Object _) {});
    return _chain;
  }

  Future<Result<void>> _startNow(DangerDetectorOptions options, bool requestPermission) async {
    if (!options.keywords && !options.sounds) return const Err('Nothing to listen for');
    final recorder = _newRecorder();
    _recorder = recorder;
    try {
      if (!await recorder.hasPermission(request: requestPermission)) {
        await _stopNow();
        return const Err('Microphone permission is off');
      }
      final dir = await _installer.install();

      final inbox = ReceivePort();
      _inbox = inbox;
      final ready = Completer<Result<void>>();
      inbox.listen((msg) {
        if (msg is SendPort) {
          _worker = msg;
        } else if (msg is Map) {
          _onWorker(msg, ready);
        } else if (msg == null || msg is List) {
          // The worker exited (null) or crashed (error list). Never show
          // "listening" over a dead isolate; the controller's periodic check
          // restarts it.
          if (!ready.isCompleted) ready.complete(const Err('The listener stopped unexpectedly'));
          if (_inbox == inbox) unawaited(stop());
        }
      });
      _isolate = await Isolate.spawn(
        dangerWorkerMain,
        DangerWorkerConfig(
          reply: inbox.sendPort,
          modelDir: dir,
          keywords: options.keywords,
          sounds: options.sounds,
          keywordThreshold: options.keywordModelThreshold,
        ),
        debugName: 'danger-listener',
        errorsAreFatal: true,
        onError: inbox.sendPort,
        onExit: inbox.sendPort,
      );
      final r = await ready.future.timeout(
        const Duration(seconds: 20),
        onTimeout: () => const Err('Models took too long to load'),
      );
      if (!r.isOk) {
        await _stopNow();
        return r;
      }

      final audio = await recorder.startStream(const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: DangerAudio.sampleRate,
        numChannels: 1,
      ));
      _audioSub = audio.listen((chunk) => _worker?.send(chunk), onError: (Object _) => unawaited(stop()));
      _running = true;
      return const Ok(null);
    } catch (e) {
      await _stopNow();
      return Err('Listener could not start', e);
    }
  }

  void _onWorker(Map<dynamic, dynamic> msg, Completer<Result<void>> ready) {
    if (msg['ready'] == true) {
      if (!ready.isCompleted) ready.complete(const Ok(null));
      return;
    }
    final error = msg['error'];
    if (error is String) {
      if (!ready.isCompleted) ready.complete(Err(error));
      return;
    }
    final level = msg['level'];
    if (level is double) {
      if (!_levels.isClosed) _levels.add(level);
      return;
    }
    final kw = msg['kw'];
    if (kw is String) {
      _signals.add(DangerSignal(kind: DangerSignalKind.keyword, label: kw, confidence: 1, at: _now()));
      return;
    }
    final snd = msg['snd'];
    final prob = msg['p'];
    if (snd is String && prob is double) {
      _signals.add(DangerSignal(kind: DangerSignalKind.sound, label: snd, confidence: prob, at: _now()));
    }
  }

  Future<void> _stopNow() async {
    _running = false;
    await _audioSub?.cancel();
    _audioSub = null;
    final recorder = _recorder;
    _recorder = null;
    if (recorder != null) {
      try {
        await recorder.stop();
      } catch (_) {}
      try {
        await recorder.dispose();
      } catch (_) {}
    }
    _worker?.send('stop');
    _worker = null;
    // The worker frees native memory and exits on 'stop'; kill it shortly
    // after in case it is wedged.
    final isolate = _isolate;
    _isolate = null;
    if (isolate != null) {
      Timer(const Duration(seconds: 2), () => isolate.kill(priority: Isolate.immediate));
    }
    _inbox?.close();
    _inbox = null;
  }
}
