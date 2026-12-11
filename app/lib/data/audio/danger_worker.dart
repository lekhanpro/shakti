import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'danger_models.dart';

/// Everything the inference isolate needs. Sendable (plain values only).
class DangerWorkerConfig {
  const DangerWorkerConfig({
    required this.reply,
    required this.modelDir,
    required this.keywords,
    required this.sounds,
    required this.keywordThreshold,
  });

  final SendPort reply;
  final String modelDir;
  final bool keywords;
  final bool sounds;
  final double keywordThreshold;
}

/// Audio constants shared with the detector.
abstract final class DangerAudio {
  static const sampleRate = 16000;

  /// Sound tagging looks at 2 s of audio every 1 s.
  static const tagWindow = 2 * sampleRate;
  static const tagHop = sampleRate;

  /// Below this RMS (about -40 dBFS) the tagger is skipped to save battery.
  static const silenceRms = 0.01;

  /// Tagger hits below this are not reported at all (the policy applies the
  /// user's real threshold; this only keeps the port quiet).
  static const reportFloor = 0.2;
}

/// Isolate entry point. Owns the native keyword spotter and audio tagger so
/// inference never runs on the UI thread.
///
/// Protocol, worker to main: first a [SendPort]; then `{'ready': true}` or
/// `{'error': message}`; then any of `{'level': double}`,
/// `{'kw': label}`, `{'snd': label, 'p': prob}`.
/// Main to worker: [Uint8List] of 16-bit little-endian mono PCM at 16 kHz,
/// or the string `'stop'`.
void dangerWorkerMain(DangerWorkerConfig cfg) {
  final inbox = ReceivePort();
  cfg.reply.send(inbox.sendPort);

  sherpa.KeywordSpotter? spotter;
  sherpa.OnlineStream? kwStream;
  sherpa.AudioTagging? tagger;
  try {
    sherpa.initBindings();
    String path(ModelFile f) => '${cfg.modelDir}/${f.name}';
    if (cfg.keywords) {
      spotter = sherpa.KeywordSpotter(sherpa.KeywordSpotterConfig(
        model: sherpa.OnlineModelConfig(
          transducer: sherpa.OnlineTransducerModelConfig(
            encoder: path(kwsEncoder),
            decoder: path(kwsDecoder),
            joiner: path(kwsJoiner),
          ),
          tokens: path(kwsTokens),
          numThreads: 1,
          debug: false,
        ),
        keywordsFile: '${cfg.modelDir}/keywords.txt',
        keywordsThreshold: cfg.keywordThreshold,
      ));
      kwStream = spotter.createStream();
    }
    if (cfg.sounds) {
      tagger = sherpa.AudioTagging(
        config: sherpa.AudioTaggingConfig(
          model: sherpa.AudioTaggingModelConfig(ced: path(taggerModel), numThreads: 1, debug: false),
          labels: path(taggerLabels),
        ),
      );
    }
  } catch (e) {
    kwStream?.free();
    spotter?.free();
    tagger?.free();
    cfg.reply.send({'error': 'Models could not be loaded: $e'});
    inbox.close();
    return;
  }
  cfg.reply.send({'ready': true});

  final pcm = PcmDecoder();
  final ring = Float32List(DangerAudio.tagWindow);
  var ringFilled = 0;
  var sinceTag = 0;

  inbox.listen((msg) {
    if (msg is! Uint8List) {
      // 'stop' or anything unexpected: release native memory and exit.
      kwStream?.free();
      spotter?.free();
      tagger?.free();
      inbox.close();
      return;
    }
    final samples = pcm.decode(msg);
    if (samples.isEmpty) return;
    cfg.reply.send({'level': levelOf(samples)});

    final kws = spotter;
    final stream = kwStream;
    if (kws != null && stream != null) {
      stream.acceptWaveform(samples: samples, sampleRate: DangerAudio.sampleRate);
      while (kws.isReady(stream)) {
        kws.decode(stream);
        final word = kws.getResult(stream).keyword;
        if (word.isNotEmpty) {
          kws.reset(stream);
          cfg.reply.send({'kw': keywordLabelFromResult(word)});
        }
      }
    }

    final tag = tagger;
    if (tag == null) return;
    // Slide the 2 s window.
    final n = samples.length;
    if (n >= ring.length) {
      ring.setAll(0, samples.sublist(n - ring.length));
    } else {
      ring.setRange(0, ring.length - n, ring, n);
      ring.setRange(ring.length - n, ring.length, samples);
    }
    ringFilled = math.min(ring.length, ringFilled + n);
    sinceTag += n;
    if (ringFilled < ring.length || sinceTag < DangerAudio.tagHop) return;
    sinceTag = 0;
    if (rms(ring) < DangerAudio.silenceRms) return;

    final s = tag.createStream();
    try {
      s.acceptWaveform(samples: ring, sampleRate: DangerAudio.sampleRate);
      // Ask for every class: a scream can rank below speech or music.
      final events = tag.compute(stream: s, topK: 527);
      for (final e in events) {
        final label = dangerSoundClasses[e.index];
        if (label != null && e.prob >= DangerAudio.reportFloor) {
          cfg.reply.send({'snd': label, 'p': e.prob});
        }
      }
    } finally {
      s.free();
    }
  });
}

/// Converts a byte stream of 16-bit little-endian PCM into floats in
/// [-1, 1], carrying an odd trailing byte over to the next chunk.
class PcmDecoder {
  int? _carry;

  Float32List decode(Uint8List bytes) {
    var data = bytes;
    final carry = _carry;
    if (carry != null) {
      data = Uint8List(bytes.length + 1)
        ..[0] = carry
        ..setRange(1, bytes.length + 1, bytes);
      _carry = null;
    }
    final count = data.length ~/ 2;
    if (data.length.isOdd) _carry = data[data.length - 1];
    final view = ByteData.sublistView(data);
    final out = Float32List(count);
    for (var i = 0; i < count; i++) {
      out[i] = view.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return out;
  }
}

double rms(Float32List s) {
  if (s.isEmpty) return 0;
  var sum = 0.0;
  for (final v in s) {
    sum += v * v;
  }
  return math.sqrt(sum / s.length);
}

/// Loudness for the meter: RMS mapped from -60..0 dBFS onto 0..1.
double levelOf(Float32List s) {
  final r = rms(s);
  if (r <= 0) return 0;
  final db = 20 * math.log(r) / math.ln10;
  return ((db + 60) / 60).clamp(0.0, 1.0);
}
