import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/result.dart';

/// Boundary-free basemap style JSON for the light (`false`) or dark (`true`)
/// appearance. Invalidate to retry after a failure.
final mapStyleProvider = FutureProvider.family<Result<String>, bool>(
  (ref, dark) => ref.read(mapStyleServiceProvider).style(dark: dark),
);
