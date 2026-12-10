import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/config/backend_config.dart';

String _jwt(Map<String, Object?> claims) {
  String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.${part(claims)}.signature';
}

void main() {
  const url = 'https://abcdefghijklmnopqrst.supabase.co';

  test('accepts a publishable key and a legacy anon JWT', () {
    expect(backendConfigProblem(url, 'sb_publishable_AbC123_xyz-9'), isNull);
    expect(backendConfigProblem(url, _jwt({'role': 'anon'})), isNull);
    expect(backendConfigProblem('http://127.0.0.1:54321', 'sb_publishable_local'), isNull);
  });

  test('rejects the example placeholder values', () {
    expect(backendConfigProblem(url, 'YOUR_PUBLIC_SUPABASE_PUBLISHABLE_KEY'), contains('placeholder'));
    expect(
      backendConfigProblem('https://YOUR_PROJECT_REF.supabase.co', 'sb_publishable_abc'),
      contains('SUPABASE_URL'),
    );
  });

  test('rejects missing values, plain HTTP and private keys', () {
    expect(backendConfigProblem('', ''), contains('not set'));
    expect(backendConfigProblem('http://abc.supabase.co', 'sb_publishable_abc'), contains('SUPABASE_URL'));
    expect(backendConfigProblem(url, 'sb_secret_abc'), contains('secret'));
    expect(backendConfigProblem(url, _jwt({'role': 'service_role'})), isNotNull);
  });
}
