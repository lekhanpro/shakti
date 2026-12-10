import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import '../../domain/services/services.dart';

/// AES-256-GCM for Safe Home records. Same load-or-create key pattern as the
/// evidence vault, with its own key so the two can be erased separately.
///
/// Sealed form: `v1.<base64 nonce>.<base64 mac>.<base64 ciphertext>`.
class AesRecordCipher implements RecordCipher {
  AesRecordCipher(this._store, {this.keyName = defaultKeyName});

  static const defaultKeyName = 'safehome.aes256.v1';

  final SecureStore _store;
  final String keyName;
  final _cipher = AesGcm.with256bits();
  Future<SecretKey>? _keyInFlight;

  Future<SecretKey> _key() => _keyInFlight ??= _loadKey().catchError((Object e) {
    _keyInFlight = null;
    throw e;
  });

  Future<SecretKey> _loadKey() async {
    final encoded = await _store.read(keyName);
    if (encoded != null) return SecretKey(base64Decode(encoded));
    final key = await _cipher.newSecretKey();
    await _store.write(keyName, base64Encode(await key.extractBytes()));
    return key;
  }

  @override
  Future<String> seal(String plaintext) async {
    final box = await _cipher.encrypt(utf8.encode(plaintext), secretKey: await _key());
    return ['v1', base64Encode(box.nonce), base64Encode(box.mac.bytes), base64Encode(box.cipherText)].join('.');
  }

  @override
  Future<String?> open(String sealed) async {
    final parts = sealed.split('.');
    if (parts.length != 4 || parts[0] != 'v1') return null;
    try {
      final clear = await _cipher.decrypt(
        SecretBox(base64Decode(parts[3]), nonce: base64Decode(parts[1]), mac: Mac(base64Decode(parts[2]))),
        secretKey: await _key(),
      );
      return utf8.decode(clear);
    } on SecretBoxAuthenticationError {
      return null;
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  @override
  Future<void> destroyKey() async {
    _keyInFlight = null;
    await _store.delete(keyName);
  }
}
