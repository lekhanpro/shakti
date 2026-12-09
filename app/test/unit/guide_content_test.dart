import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/features/guides/application/guide_content.dart';

void main() {
  test('every guide has content and a unique id', () {
    expect(
      safetyGuides.map((g) => g.id).toSet(),
      hasLength(safetyGuides.length),
    );
    for (final g in safetyGuides) {
      expect(g.title, isNotEmpty);
      expect(g.tips, isNotEmpty);
    }
  });

  test('search matches title, tips and keywords case-insensitively', () {
    List<String> ids(String q) =>
        safetyGuides.where((g) => g.matches(q)).map((g) => g.id).toList();
    expect(ids(''), hasLength(safetyGuides.length));
    expect(ids('ZERO FIR'), contains('rights'));
    expect(ids('uber'), ['ride']);
    expect(ids('cybercrime.gov.in'), ['online']);
    expect(ids('qwertyuiop'), isEmpty);
  });

  test('only the approved helpline numbers appear', () {
    final digits = RegExp(r'\d{3,}');
    final text = [
      for (final g in safetyGuides) ...[g.title, g.summary, ...g.tips],
      guidesDisclaimer,
    ].join(' ');
    final numbers = digits.allMatches(text).map((m) => m.group(0)).toSet();
    expect(numbers.difference({'112', '181', '1091', '1098'}), isEmpty);
  });
}
