import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Loaded only when the licenses page is opened; no startup I/O or network.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(
      'assets/fonts/OFL-GoogleSansFlex.txt',
    );
    yield LicenseEntryWithLineBreaks(['Google Sans Flex'], text);
  });
}
