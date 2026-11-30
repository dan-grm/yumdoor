import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../core/failures.dart';

/// [request], loaded again once the server can be reached if it failed
/// because it couldn't, so what was opened offline gets its content back.
/// Call it from a provider; the provider is the one that reloads.
Future<T> reloadOnline<T>(Ref ref, Future<T> request) async {
  try {
    return await request;
  } on OfflineFailure {
    ref.listen(isOfflineProvider, (_, offline) {
      if (!offline) ref.invalidateSelf();
    });
    rethrow;
  }
}
