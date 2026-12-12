import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'danger_models.dart';

/// Copies the bundled models out of the APK into app-private storage, since
/// sherpa-onnx loads models from file paths. Each file is SHA-256 checked
/// when copied; a version marker skips the copy on later starts.
class DangerModelInstaller {
  DangerModelInstaller({
    Future<Directory> Function()? baseDir,
    Future<ByteData> Function(String asset)? loadAsset,
    this.files = dangerModelFiles,
  })  : _baseDir = baseDir ?? getApplicationSupportDirectory,
        _load = loadAsset ?? rootBundle.load;

  final Future<Directory> Function() _baseDir;
  final Future<ByteData> Function(String) _load;
  final List<ModelFile> files;

  static const _marker = '.installed';

  /// Returns the directory holding verified model files and `keywords.txt`.
  /// Throws [StateError] when a bundled file does not match its hash.
  Future<String> install() async {
    final dir = Directory(p.join((await _baseDir()).path, 'danger_models'));
    final marker = File(p.join(dir.path, _marker));
    final keywords = File(p.join(dir.path, 'keywords.txt'));
    final want = '$dangerModelsVersion';
    if (await marker.exists() && (await marker.readAsString()).trim() == want && await _sizesMatch(dir)) {
      await keywords.writeAsString(keywordsFileContent(), flush: true);
      return dir.path;
    }
    await dir.create(recursive: true);
    if (await marker.exists()) await marker.delete();
    for (final f in files) {
      final data = await _load(f.asset);
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      final digest = sha256.convert(bytes).toString();
      if (digest != f.sha256) {
        throw StateError('Model ${f.name} failed its integrity check');
      }
      final tmp = File(p.join(dir.path, '${f.name}.part'));
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(p.join(dir.path, f.name));
    }
    await keywords.writeAsString(keywordsFileContent(), flush: true);
    await marker.writeAsString(want, flush: true);
    return dir.path;
  }

  Future<bool> _sizesMatch(Directory dir) async {
    for (final f in files) {
      final file = File(p.join(dir.path, f.name));
      if (!await file.exists() || await file.length() != f.bytes) return false;
    }
    return true;
  }
}
