import 'safe_area_insets.dart';

/// Flutter reports the insets of native apps itself.
class PlatformSafeAreaInsets implements SafeAreaInsets {
  @override
  EdgeInsetsValues get current => noInsets;

  @override
  Stream<EdgeInsetsValues> get changes => const Stream.empty();

  @override
  void dispose() {}
}
