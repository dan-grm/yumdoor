import 'package:yumdoor/platform/web_renderer/web_renderer.dart';

/// A [WebRenderer] with settable answers that records the switches instead of
/// reloading. Defaults to a native app (no web build).
class FakeWebRenderer implements WebRenderer {
  FakeWebRenderer({
    this.running,
    this.offersTrial = false,
    this.trialOn = false,
  });

  @override
  WebBuild? running;

  @override
  bool offersTrial;

  @override
  bool trialOn;

  /// The values passed to [setTrial], in order.
  final switches = <bool>[];

  @override
  void setTrial({required bool on}) => switches.add(on);
}
