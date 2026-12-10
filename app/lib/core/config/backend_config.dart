import 'dart:convert';

/// Why the public Supabase build values cannot be used, or null when they can.
///
/// Mirrors `scripts/check-ai.mjs`: a placeholder or private key must never be
/// treated as a configured backend, because every cloud call would then fail
/// at sign-in while the UI claimed online AI was available.
String? backendConfigProblem(String url, String key) {
  final u = url.trim();
  final k = key.trim();
  if (u.isEmpty || k.isEmpty) return 'SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY are not set in this build';
  final base = Uri.tryParse(u);
  final local = base != null && const {'localhost', '127.0.0.1', '::1'}.contains(base.host);
  if (base == null ||
      base.host.isEmpty ||
      !(base.scheme == 'https' || (local && base.scheme == 'http')) ||
      RegExp('YOUR_PROJECT|example\\.', caseSensitive: false).hasMatch(base.host)) {
    return 'SUPABASE_URL is not a real Supabase project URL';
  }
  if (RegExp(r'^sb_publishable_[A-Za-z0-9_-]+$').hasMatch(k)) return null;
  final parts = k.split('.');
  if (parts.length == 3) {
    try {
      final claims = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      if (claims is Map && claims['role'] == 'anon') return null;
    } catch (_) {
      /* Fall through: not a decodable JWT. */
    }
  }
  if (k.startsWith('sb_secret_')) return 'A secret key was supplied; the app needs the publishable key';
  return 'SUPABASE_PUBLISHABLE_KEY is a placeholder or not a publishable/anon key';
}
