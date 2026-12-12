import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/data/audio/danger_models.dart';
import 'package:shakti/data/audio/danger_worker.dart';
import 'package:shakti/data/audio/model_installer.dart';
import 'package:shakti/data/local/app_database.dart';
import 'package:shakti/data/repositories/danger_listener_settings_repository.dart';
import 'package:shakti/domain/entities/danger_listener.dart';

void main() {
  group('DriftDangerListenerSettingsRepository', () {
    late AppDatabase db;
    late DriftDangerListenerSettingsRepository repo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      repo = DriftDangerListenerSettingsRepository(db);
    });
    tearDown(() => db.close());

    test('defaults to off before anything is saved', () async {
      final s = await repo.load();
      expect(s, const DangerListenerSettings());
      expect(s.active, isFalse);
    });

    test('persists and watches changes', () async {
      final seen = <DangerListenerSettings>[];
      final sub = repo.watch().listen(seen.add);
      const v = DangerListenerSettings(
        enabled: true,
        consentGiven: true,
        sensitivity: DangerSensitivity.low,
        quietHoursEnabled: true,
      );
      await repo.save(v);
      expect(await repo.load(), v);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(seen.last, v);
      await sub.cancel();
    });

    test('does not touch the main settings row', () async {
      await repo.save(const DangerListenerSettings(enabled: true, consentGiven: true));
      final rows = await db.select(db.kv).get();
      expect(rows.map((r) => r.key), ['danger_listener']);
    });

    test('corrupt JSON loads as off', () async {
      await db.into(db.kv).insertOnConflictUpdate(
            KvCompanion(key: const Value('danger_listener'), value: const Value('{not json')),
          );
      expect(await repo.load(), const DangerListenerSettings());
    });
  });

  group('bundled models', () {
    test('every bundled file matches its recorded size and SHA-256', () {
      for (final f in dangerModelFiles) {
        final bytes = File(f.asset).readAsBytesSync();
        expect(bytes.length, f.bytes, reason: f.asset);
        expect(sha256.convert(bytes).toString(), f.sha256, reason: f.asset);
      }
    });

    test('every keyword token exists in the model vocabulary', () {
      final vocab = File(kwsTokens.asset)
          .readAsLinesSync()
          .where((l) => l.trim().isNotEmpty)
          .map((l) => l.split(' ').first)
          .toSet();
      for (final k in dangerKeywords) {
        for (final t in k.tokens.split(' ')) {
          expect(vocab, contains(t), reason: '${k.label}: $t');
        }
      }
    });

    test('the target sound classes are the AudioSet labels we expect', () {
      final rows = {
        for (final line in File(taggerLabels.asset).readAsLinesSync().skip(1))
          if (line.trim().isNotEmpty) int.parse(line.split(',').first): line,
      };
      expect(rows[14], contains('Screaming'));
      expect(rows[8], contains('Shout'));
      expect(rows[11], contains('Yell'));
      expect(rows[22], contains('Crying, sobbing'));
      expect(rows[443], contains('Shatter'));
    });

    test('keywords file uses one "tokens @LABEL" line per phrase', () {
      final lines = const LineSplitter().convert(keywordsFileContent());
      expect(lines, hasLength(dangerKeywords.length));
      expect(lines.first, '▁HELP ▁ME @help_me');
      for (final l in lines) {
        expect(RegExp(r'^\S+( \S+)* @[a-z_]+$').hasMatch(l), isTrue, reason: l);
      }
      expect(keywordLabelFromResult('mujhe_chhodo'), 'mujhe chhodo');
    });
  });

  group('DangerModelInstaller', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('danger_models'));
    tearDown(() => tmp.deleteSync(recursive: true));

    Future<ByteData> fromDisk(String asset) async => ByteData.sublistView(File(asset).readAsBytesSync());

    test('copies verified files and writes the keyword list', () async {
      var loads = 0;
      final installer = DangerModelInstaller(
        baseDir: () async => tmp,
        loadAsset: (a) {
          loads++;
          return fromDisk(a);
        },
      );
      final dir = await installer.install();
      for (final f in dangerModelFiles) {
        expect(File('$dir/${f.name}').lengthSync(), f.bytes);
      }
      expect(File('$dir/keywords.txt').readAsStringSync(), keywordsFileContent());
      expect(loads, dangerModelFiles.length);

      // Second start: nothing is copied again.
      await installer.install();
      expect(loads, dangerModelFiles.length);
    });

    test('refuses a tampered model', () async {
      final installer = DangerModelInstaller(
        baseDir: () async => tmp,
        files: const [(asset: 'x', name: 'x.onnx', bytes: 3, sha256: '00')],
        loadAsset: (_) async => ByteData.sublistView(Uint8List.fromList([1, 2, 3])),
      );
      await expectLater(installer.install(), throwsStateError);
      expect(File('${tmp.path}/danger_models/x.onnx').existsSync(), isFalse);
    });
  });

  group('audio helpers', () {
    test('PCM decoding handles little-endian samples split across chunks', () {
      final d = PcmDecoder();
      // 0x4000 = 16384 -> 0.5; 0xC000 = -16384 -> -0.5.
      final a = d.decode(Uint8List.fromList([0x00, 0x40, 0x00]));
      expect(a, [0.5]);
      final b = d.decode(Uint8List.fromList([0xC0]));
      expect(b, [-0.5]);
    });

    test('level maps silence to 0 and full scale to 1', () {
      expect(levelOf(Float32List(160)), 0);
      expect(levelOf(Float32List.fromList(List.filled(160, 1.0))), closeTo(1, 1e-6));
      final quiet = levelOf(Float32List.fromList(List.filled(160, 0.01)));
      expect(quiet, closeTo((-40 + 60) / 60, 1e-3));
    });
  });
}
