// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_avatar.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where the profile pictures of the space's users are, by user id. Loaded
/// once and shared by every place that shows a user; a failure leaves the
/// initials. `null` for guests, who may not see them.

@ProviderFor(userPictures)
final userPicturesProvider = UserPicturesProvider._();

/// Where the profile pictures of the space's users are, by user id. Loaded
/// once and shared by every place that shows a user; a failure leaves the
/// initials. `null` for guests, who may not see them.

final class UserPicturesProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<int, Uri>?>,
          Map<int, Uri>?,
          FutureOr<Map<int, Uri>?>
        >
    with $FutureModifier<Map<int, Uri>?>, $FutureProvider<Map<int, Uri>?> {
  /// Where the profile pictures of the space's users are, by user id. Loaded
  /// once and shared by every place that shows a user; a failure leaves the
  /// initials. `null` for guests, who may not see them.
  UserPicturesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'userPicturesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$userPicturesHash();

  @$internal
  @override
  $FutureProviderElement<Map<int, Uri>?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<int, Uri>?> create(Ref ref) {
    return userPictures(ref);
  }
}

String _$userPicturesHash() => r'843f8d981dff5fca89ccea32ed468a6fdf357931';
