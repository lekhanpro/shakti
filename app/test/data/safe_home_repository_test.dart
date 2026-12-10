import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/result.dart';
import 'package:shakti/data/local/app_database.dart';
import 'package:shakti/data/repositories/safe_home_repository.dart';
import 'package:shakti/data/services/aes_record_cipher.dart';
import 'package:shakti/data/services/document_services.dart';
import 'package:shakti/domain/engines/incident_hash_chain.dart';
import 'package:shakti/domain/entities/entities.dart';

import '../fakes/fakes.dart';

const _secret = 'He took my salary card again';

JournalEntry _entry(String id, {String text = _secret}) => JournalEntry(
  entryId: id,
  occurredAt: DateTime(2026, 9, 1, 21, 15, 7, 123),
  kind: IncidentKind.financialControl,
  description: text,
  witnesses: 'Sister',
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late FakeSecureStore store;
  var tick = 0;
  DateTime now() => DateTime(2026, 9, 2, 10, 0, 0, 777).add(Duration(seconds: tick++));

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = FakeSecureStore();
    tick = 0;
  });
  tearDown(() => db.close());

  group('DriftSafeHomeRepository with a fake cipher', () {
    test('appends a verifiable chain that survives a reload', () async {
      final repo = DriftSafeHomeRepository(db, FakeRecordCipher(), store, now: now);
      final first = await repo.append(_entry('a'));
      final second = await repo.append(_entry('a').revise(description: 'Edited'));
      await repo.append(_entry('b'));
      expect(first.seq, 1);
      expect(first.prevHash, IncidentHashChain.genesis);
      expect(second.prevHash, first.hash);

      final records = await repo.records();
      expect(records.map((r) => r.seq), [1, 2, 3]);
      // Millisecond timestamps survive storage, so real chains verify.
      expect(records.first.createdAt, contains('.777'));
      final anchor = await repo.anchor();
      expect(anchor!.count, 3);
      expect(IncidentHashChain.verify(records, anchor: anchor).isValid, isTrue);
      expect(IncidentHashChain.latest(records).map((e) => e.entryId).toSet(), {'a', 'b'});
      expect(records[1].entry!.revision, 2);
    });

    test('a row deleted from the database is detected', () async {
      final repo = DriftSafeHomeRepository(db, FakeRecordCipher(), store, now: now);
      for (final id in ['a', 'b', 'c']) {
        await repo.append(_entry(id));
      }
      await db.customStatement('DELETE FROM vault_records WHERE seq = 3');
      var report = IncidentHashChain.verify(await repo.records(), anchor: await repo.anchor());
      expect(report.reason, ChainBreak.truncated);
      await db.customStatement('DELETE FROM vault_records WHERE seq = 1');
      report = IncidentHashChain.verify(await repo.records(), anchor: await repo.anchor());
      expect(report.reason, ChainBreak.linkBroken);
      expect(report.brokenAt, 0);
    });

    test('a corrupted sealed value reads as unreadable', () async {
      final repo = DriftSafeHomeRepository(db, FakeRecordCipher(), store, now: now);
      await repo.append(_entry('a'));
      await db.customStatement("UPDATE vault_records SET sealed = 'garbage'");
      final records = await repo.records();
      expect(records.single.payload, isNull);
      expect(IncidentHashChain.verify(records).reason, ChainBreak.unreadable);
      await db.customStatement("UPDATE vault_records SET sealed = 'fake:${'bm90IGpzb24='}'");
      expect((await repo.records()).single.payload, isNull);
    });

    test('plan round-trips, tolerates junk, and erase removes everything', () async {
      final cipher = FakeRecordCipher();
      final repo = DriftSafeHomeRepository(db, cipher, store, now: now);
      expect((await repo.loadPlan()).done, isEmpty);
      await repo.savePlan(const SafetyPlan().toggle('docs_id', true).withNote('code_word', 'mango'));
      final plan = await repo.loadPlan();
      expect(plan.isDone('docs_id'), isTrue);
      expect(plan.note('code_word'), 'mango');

      await db.customStatement("UPDATE kv SET value = 'fake:${'bm9wZQ=='}' WHERE key = 'safehome.plan'");
      expect((await repo.loadPlan()).done, isEmpty);
      await db.customStatement("UPDATE kv SET value = 'garbage' WHERE key = 'safehome.plan'");
      expect((await repo.loadPlan()).done, isEmpty);

      await repo.append(_entry('a'));
      await repo.eraseAll();
      expect(await repo.records(), isEmpty);
      expect(await repo.anchor(), isNull);
      expect(cipher.destroyed, isTrue);
      final kv = await db.customSelect("SELECT * FROM kv WHERE key = 'safehome.plan'").get();
      expect(kv, isEmpty);
    });
  });

  group('AesRecordCipher', () {
    test('round-trips, creates one key, and rejects tampering', () async {
      final cipher = AesRecordCipher(store);
      final sealed = await cipher.seal('नमस्ते, hello');
      expect(sealed, startsWith('v1.'));
      expect(sealed, isNot(contains('hello')));
      expect(await cipher.open(sealed), 'नमस्ते, hello');
      expect(store.map.keys, [AesRecordCipher.defaultKeyName]);

      // A second instance loads the same key.
      expect(await AesRecordCipher(store).open(sealed), 'नमस्ते, hello');

      final parts = sealed.split('.');
      final flipped = parts[3].startsWith('A') ? 'B${parts[3].substring(1)}' : 'A${parts[3].substring(1)}';
      expect(await cipher.open([parts[0], parts[1], parts[2], flipped].join('.')), isNull);
      expect(await cipher.open('v1.!!.!!.!!'), isNull);
      expect(await cipher.open('v2.a.b.c'), isNull);
      expect(await cipher.open('nonsense'), isNull);
    });

    test('destroying the key makes old records unreadable', () async {
      final cipher = AesRecordCipher(store);
      final sealed = await cipher.seal('secret');
      await cipher.destroyKey();
      expect(store.map, isEmpty);
      expect(await cipher.open(sealed), isNull);
    });

    test('journal text is not readable from the database file', () async {
      final repo = DriftSafeHomeRepository(db, AesRecordCipher(store), store, now: now);
      await repo.append(_entry('a'));
      await repo.savePlan(const SafetyPlan().withNote('code_word', 'pineapple'));
      final rows = await db.customSelect('SELECT * FROM vault_records').get();
      final kv = await db.customSelect('SELECT * FROM kv').get();
      final dump = [...rows, ...kv].map((r) => r.data.toString()).join('\n');
      expect(dump, isNot(contains('salary')));
      expect(dump, isNot(contains('Sister')));
      expect(dump, isNot(contains('financialControl')));
      expect(dump, isNot(contains('pineapple')));
      final records = await repo.records();
      expect(records.single.entry!.description, _secret);
      expect(IncidentHashChain.verify(records, anchor: await repo.anchor()).isValid, isTrue);
      expect((await repo.loadPlan()).note('code_word'), 'pineapple');
    });
  });

  group('schema migration', () {
    test('v1 databases gain vault_records and keep their data', () async {
      final dir = await Directory.systemTemp.createTemp('shakti-mig');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/db.sqlite');

      // Build a current database, then turn it back into v1.
      final v2 = AppDatabase.forTesting(NativeDatabase(file));
      await v2.into(v2.kv).insert(KvCompanion.insert(key: 'settings', value: '{"userName":"Asha"}'));
      await v2.customStatement('DROP TABLE vault_records');
      await v2.customStatement('PRAGMA user_version = 1');
      await v2.close();

      final upgraded = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(upgraded.close);
      expect(upgraded.schemaVersion, 2);
      final kv = await upgraded.customSelect("SELECT value FROM kv WHERE key = 'settings'").getSingle();
      expect(kv.read<String>('value'), contains('Asha'));
      final repo = DriftSafeHomeRepository(upgraded, FakeRecordCipher(), store, now: now);
      await repo.append(_entry('a'));
      expect(await repo.records(), hasLength(1));
      final version = await upgraded.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.single, 2);
    });
  });

  group('PlatformDocumentShareService', () {
    test('only accepts plain pdf file names', () async {
      expect(PlatformDocumentShareService.isSafeFileName('personal-record.pdf'), isTrue);
      expect(PlatformDocumentShareService.isSafeFileName('../x.pdf'), isFalse);
      expect(PlatformDocumentShareService.isSafeFileName('.hidden.pdf'), isFalse);
      expect(PlatformDocumentShareService.isSafeFileName('a/b.pdf'), isFalse);
      expect(PlatformDocumentShareService.isSafeFileName('record.txt'), isFalse);
      final service = PlatformDocumentShareService(tempDirectory: () async => Directory.systemTemp);
      expect(await service.sharePdf(const [1], fileName: '../evil.pdf', subject: 's'), isA<Err<void>>());
    });

    test('reports a failure and leaves no temp copy when sharing is impossible', () async {
      final dir = await Directory.systemTemp.createTemp('shakti-share');
      addTearDown(() => dir.delete(recursive: true));
      final service = PlatformDocumentShareService(tempDirectory: () async => dir);
      // No platform channel in unit tests, so the share call throws.
      final result = await service.sharePdf(const [37, 80, 68, 70], fileName: 'record.pdf', subject: 'Record');
      expect(result, isA<Err<void>>());
      expect(File('${dir.path}/shakti-export/record.pdf').existsSync(), isFalse);
    });
  });
}
