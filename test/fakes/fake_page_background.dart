import 'package:yumdoor/platform/page_background/page_background.dart';

/// Records the colors shown.
class FakePageBackground implements PageBackground {
  final shown = <int>[];

  @override
  void show(int argb) => shown.add(argb);
}
