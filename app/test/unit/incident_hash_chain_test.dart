import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/domain/engines/incident_hash_chain.dart';
import 'package:shakti/domain/entities/entities.dart';

JournalEntry _entry(
  String id, {
  int revision = 1,
  String text = 'He shouted at me',
  IncidentKind kind = IncidentKind.verbal,
}) => JournalEntry(
  entryId: id,
  revision: revision,
  occurredAt: DateTime.utc(2026, 9, 1, 20, 30).add(Duration(days: id.hashCode % 5)),
  kind: kind,
  description: text,
  injuries: 'Bruise on arm',
  witnesses: 'Neighbour',
  evidenceIds: const ['abc.shakti'],
);

/// Builds a valid chain the same way the repository does.
List<JournalRecord> _chain(List<JournalEntry> entries) {
  final out = <JournalRecord>[];
  for (final (i, e) in entries.indexed) {
    final prev = IncidentHashChain.head(out);
    final payload = IncidentHashChain.entryPayload(e);
    final at = DateTime.utc(2026, 9, 2, 10, i).toIso8601String();
    out.add(
      JournalRecord(
        seq: i + 1,
        createdAt: at,
        prevHash: prev,
        hash: IncidentHashChain.computeHash(prev, payload, at),
        payload: payload,
      ),
    );
  }
  return out;
}

JournalRecord _copy(JournalRecord r, {int? seq, String? payload, String? createdAt, bool dropPayload = false}) =>
    JournalRecord(
      seq: seq ?? r.seq,
      createdAt: createdAt ?? r.createdAt,
      prevHash: r.prevHash,
      hash: r.hash,
      payload: dropPayload ? null : (payload ?? r.payload),
    );

void main() {
  final entries = [_entry('a'), _entry('b', kind: IncidentKind.physical), _entry('c'), _entry('d')];

  group('verify', () {
    test('an empty chain and a valid chain pass', () {
      expect(IncidentHashChain.verify(const []).isValid, isTrue);
      expect(IncidentHashChain.verify(const []).summary, 'No entries yet');
      final chain = _chain(entries);
      final report = IncidentHashChain.verify(chain);
      expect(report.isValid, isTrue);
      expect(report.length, 4);
      expect(report.summary, 'All 4 records verified');
      expect(chain.first.prevHash, IncidentHashChain.genesis);
      expect(chain.first.hash, hasLength(64));
    });

    test('an edited entry is reported at that record', () {
      final chain = _chain(entries);
      final edited = _entry('b', kind: IncidentKind.physical, text: 'Nothing happened');
      chain[1] = _copy(chain[1], payload: IncidentHashChain.entryPayload(edited));
      final report = IncidentHashChain.verify(chain);
      expect(report.isValid, isFalse);
      expect(report.brokenAt, 1);
      expect(report.reason, ChainBreak.contentChanged);
      expect(report.summary, contains('Record 2'));
    });

    test('a changed written-at time is detected', () {
      final chain = _chain(entries);
      chain[2] = _copy(chain[2], createdAt: DateTime.utc(2020).toIso8601String());
      expect(IncidentHashChain.verify(chain).reason, ChainBreak.contentChanged);
      expect(IncidentHashChain.verify(chain).brokenAt, 2);
    });

    test('a deleted middle entry breaks the next link', () {
      final chain = _chain(entries)..removeAt(1);
      final report = IncidentHashChain.verify(chain);
      expect(report.isValid, isFalse);
      expect(report.brokenAt, 1);
      expect(report.reason, ChainBreak.linkBroken);
    });

    test('a deleted middle entry with renumbered seq still breaks the link', () {
      final chain = _chain(entries)..removeAt(1);
      final renumbered = [for (final (i, r) in chain.indexed) _copy(r, seq: i + 1)];
      final report = IncidentHashChain.verify(renumbered);
      expect(report.brokenAt, 1);
      expect(report.reason, ChainBreak.linkBroken);
    });

    test('a deleted last entry is caught only through the anchor', () {
      final full = _chain(entries);
      final anchor = ChainAnchor(count: full.length, headHash: full.last.hash);
      final truncated = full.sublist(0, 3);
      expect(IncidentHashChain.verify(truncated).isValid, isTrue);
      final report = IncidentHashChain.verify(truncated, anchor: anchor);
      expect(report.reason, ChainBreak.truncated);
      expect(report.brokenAt, 3);
      expect(report.summary, 'The newest records are missing');
      expect(IncidentHashChain.verify(full, anchor: anchor).isValid, isTrue);
    });

    test('a replaced head with the same count fails the anchor', () {
      final full = _chain(entries);
      final anchor = ChainAnchor(count: 4, headHash: full.last.hash);
      final other = _chain([...entries.take(3), _entry('z')]);
      expect(IncidentHashChain.verify(other, anchor: anchor).reason, ChainBreak.truncated);
    });

    test('a stale anchor behind the chain is tolerated (crash before anchor write)', () {
      final full = _chain(entries);
      final anchor = ChainAnchor(count: 3, headHash: full[2].hash);
      expect(IncidentHashChain.verify(full, anchor: anchor).isValid, isTrue);
    });

    test('reordered records are reported at the first moved record', () {
      final chain = _chain(entries);
      final swapped = [chain[0], chain[2], chain[1], chain[3]];
      final report = IncidentHashChain.verify(swapped);
      expect(report.isValid, isFalse);
      expect(report.brokenAt, 1);
      expect(report.reason, ChainBreak.linkBroken);
    });

    test('reordered records with swapped seq numbers are still caught', () {
      final chain = _chain(entries);
      final swapped = [chain[0], _copy(chain[2], seq: 2), _copy(chain[1], seq: 3), chain[3]];
      expect(IncidentHashChain.verify(swapped).reason, ChainBreak.linkBroken);
      expect(IncidentHashChain.verify(swapped).brokenAt, 1);
    });

    test('a skipped sequence number with an intact link is a sequence gap', () {
      final chain = _chain(entries);
      chain[1] = _copy(chain[1], seq: 7);
      final report = IncidentHashChain.verify(chain);
      expect(report.reason, ChainBreak.sequenceGap);
      expect(report.summary, contains('missing before record 2'));
    });

    test('an unreadable record is reported', () {
      final chain = _chain(entries);
      chain[3] = _copy(chain[3], dropPayload: true);
      final report = IncidentHashChain.verify(chain);
      expect(report.reason, ChainBreak.unreadable);
      expect(report.brokenAt, 3);
      expect(report.summary, contains('could not be decrypted'));
    });

    test('every failure has a readable summary', () {
      for (final reason in ChainBreak.values) {
        final r = ChainReport.broken(length: 2, brokenAt: 0, reason: reason);
        expect(r.summary, isNotEmpty);
      }
    });
  });

  group('canonical JSON', () {
    test('sorts keys recursively and is stable', () {
      expect(
        IncidentHashChain.canonicalJson({
          'b': 1,
          'a': {
            'd': [
              3,
              {'z': 1, 'y': 2},
            ],
            'c': null,
          },
        }),
        '{"a":{"c":null,"d":[3,{"y":2,"z":1}]},"b":1}',
      );
      final e = _entry('a');
      expect(IncidentHashChain.entryPayload(e), IncidentHashChain.entryPayload(JournalEntry.fromJson(e.toJson())));
    });

    test('hash covers every part of the input', () {
      final h = IncidentHashChain.computeHash(IncidentHashChain.genesis, '{}', 't');
      expect(h, isNot(IncidentHashChain.computeHash(IncidentHashChain.genesis, '{}', 'u')));
      expect(h, isNot(IncidentHashChain.computeHash('1' * 64, '{}', 't')));
      expect(h, isNot(IncidentHashChain.computeHash(IncidentHashChain.genesis, '{"a":1}', 't')));
    });
  });

  group('entries and revisions', () {
    test('revise keeps the id and bumps the revision', () {
      final e = _entry('a');
      final r = e.revise(description: 'Updated', kind: IncidentKind.threats);
      expect(r.entryId, 'a');
      expect(r.revision, 2);
      expect(r.isEdit, isTrue);
      expect(r.description, 'Updated');
      expect(r.injuries, e.injuries);
      expect(e.isEdit, isFalse);
    });

    test('latest picks the newest revision of each entry, newest incident first', () {
      final a = _entry('a');
      final b = JournalEntry(
        entryId: 'b',
        occurredAt: DateTime.utc(2026, 10, 1),
        kind: IncidentKind.isolation,
        description: 'Locked in',
      );
      final chain = _chain([a, b, a.revise(description: 'Second version')]);
      final latest = IncidentHashChain.latest([...chain, _copy(chain.first, seq: 9, dropPayload: true)]);
      expect(latest.map((e) => e.entryId), ['b', 'a']);
      expect(latest.last.description, 'Second version');
      expect(latest.last.revision, 2);
    });

    test('fromJson round-trips and rejects malformed input', () {
      final e = _entry('a');
      final back = JournalEntry.fromJson(e.toJson());
      expect(back.toJson(), e.toJson());
      expect(() => JournalEntry.fromJson(const {'entryId': 'x'}), throwsFormatException);
      expect(
        () => JournalEntry.fromJson(const {'entryId': '', 'revision': 1, 'occurredAt': '2026-01-01'}),
        throwsFormatException,
      );
      final lenient = JournalEntry.fromJson(const {
        'entryId': 'x',
        'revision': 1,
        'occurredAt': '2026-01-01T00:00:00.000Z',
        'kind': 'unknown',
        'evidenceIds': [1, 'ok'],
      });
      expect(lenient.kind, IncidentKind.other);
      expect(lenient.evidenceIds, ['ok']);
      expect(lenient.description, '');
    });

    test('record.entry is null for missing or malformed payloads', () {
      JournalRecord rec(String? p) => JournalRecord(seq: 1, createdAt: '', prevHash: '', hash: '', payload: p);
      expect(rec(null).entry, isNull);
      expect(rec('not json').entry, isNull);
      expect(rec('[1,2]').entry, isNull);
      expect(rec('{"entryId":"x"}').entry, isNull);
      expect(rec('{"entryId":"x","revision":"1","occurredAt":"x"}').entry, isNull);
    });
  });

  group('anchor and plan', () {
    test('anchor encodes and decodes, rejecting junk', () {
      const a = ChainAnchor(count: 3, headHash: 'abc');
      final back = ChainAnchor.decode(a.encode())!;
      expect(back.count, 3);
      expect(back.headHash, 'abc');
      expect(ChainAnchor.decode(null), isNull);
      expect(ChainAnchor.decode('nope'), isNull);
      expect(ChainAnchor.decode(':abc'), isNull);
      expect(ChainAnchor.decode('x:abc'), isNull);
      expect(ChainAnchor.decode('-1:abc'), isNull);
    });

    test('safety plan toggles, notes and JSON', () {
      var p = const SafetyPlan().toggle('docs_id', true).withNote('code_word', '  mango  ');
      expect(p.isDone('docs_id'), isTrue);
      expect(p.note('code_word'), 'mango');
      p = p.toggle('docs_id', false).withNote('code_word', ' ');
      expect(p.isDone('docs_id'), isFalse);
      expect(p.note('code_word'), '');
      final full = const SafetyPlan().toggle('b', true).toggle('a', true).withNote('k', 'v');
      final back = SafetyPlan.fromJson(full.toJson());
      expect(back.done, {'a', 'b'});
      expect(back.notes, {'k': 'v'});
      expect(full.toJson()['done'], ['a', 'b']);
      expect(SafetyPlan.fromJson('junk').done, isEmpty);
      expect(
        SafetyPlan.fromJson(const {
          'done': 'x',
          'notes': {'a': 1, 'b': 'ok'},
        }).notes,
        {'b': 'ok'},
      );
    });

    test('incident kinds parse with a safe fallback', () {
      expect(IncidentKind.parse('financialControl'), IncidentKind.financialControl);
      expect(IncidentKind.parse(null), IncidentKind.other);
      expect(IncidentKind.values.map((k) => k.label), contains('Financial control'));
    });
  });
}
