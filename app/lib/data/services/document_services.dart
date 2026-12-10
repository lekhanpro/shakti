import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/result.dart';
import '../../domain/services/services.dart';

/// Writes the document to a private temp folder, opens the share sheet,
/// then deletes the temp copy. Nothing is shared without a user action.
class PlatformDocumentShareService implements DocumentShareService {
  PlatformDocumentShareService({Future<Directory> Function()? tempDirectory})
    : _tempDirectory = tempDirectory ?? getTemporaryDirectory;

  final Future<Directory> Function() _tempDirectory;

  /// Only a plain file name: no folders, no dot files.
  static bool isSafeFileName(String name) => RegExp(r'^[A-Za-z0-9][A-Za-z0-9 _.-]{0,80}\.pdf$').hasMatch(name);

  @override
  Future<Result<void>> sharePdf(List<int> bytes, {required String fileName, required String subject}) async {
    if (!isSafeFileName(fileName)) return const Err('Invalid file name');
    File? file;
    try {
      final dir = await Directory(p.join((await _tempDirectory()).path, 'shakti-export')).create(recursive: true);
      file = File(p.join(dir.path, fileName));
      await file.writeAsBytes(Uint8List.fromList(bytes), flush: true);
      // coverage:ignore-start
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/pdf')],
          subject: subject,
        ),
      );
      if (result.status == ShareResultStatus.unavailable) return const Err('Sharing is unavailable');
      return const Ok(null);
      // coverage:ignore-end
    } catch (e) {
      return Err('Could not share the document', e);
    } finally {
      if (file != null && await file.exists()) await file.delete();
    }
  }
}

// coverage:ignore-start
/// Opens the dialer through a `tel:` link; the user still presses call.
class PlatformDialerService implements DialerService {
  const PlatformDialerService();

  @override
  Future<bool> dial(String number) async {
    try {
      return await launchUrl(Uri(scheme: 'tel', path: number));
    } catch (_) {
      return false;
    }
  }
}
// coverage:ignore-end
