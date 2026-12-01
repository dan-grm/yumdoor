import 'dart:async';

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

/// Loads [ref]'s provider again once the server can be reached, for content
/// shown from the offline cache.
///
/// If the app doesn't count as offline (the request timed out, or another
/// one got an answer meanwhile), it tries again after [retryOnlineAfter],
/// unless [retryAfterTimeout] is `false`.
void reloadWhenOnline(Ref ref, {bool retryAfterTimeout = true}) {
  ref.listen(isOfflineProvider, (_, offline) {
    if (!offline) ref.invalidateSelf();
  });
  if (retryAfterTimeout && !ref.read(isOfflineProvider)) {
    final timer = Timer(retryOnlineAfter, ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
}

/// How long content shown from the offline cache waits before asking the
/// server again while the app doesn't count as offline.
const retryOnlineAfter = Duration(seconds: 15);
