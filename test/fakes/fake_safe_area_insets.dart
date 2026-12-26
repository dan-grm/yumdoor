import 'dart:async';

import 'package:yumdoor/platform/safe_area/safe_area_insets.dart';

/// Insets that tests [set].
class FakeSafeAreaInsets implements SafeAreaInsets {
  FakeSafeAreaInsets([this._current = noInsets]);

  final _changes = StreamController<EdgeInsetsValues>.broadcast();
  EdgeInsetsValues _current;

  void set(EdgeInsetsValues insets) => _changes.add(_current = insets);

  @override
  EdgeInsetsValues get current => _current;

  @override
  Stream<EdgeInsetsValues> get changes => _changes.stream;

  @override
  void dispose() => unawaited(_changes.close());
}
