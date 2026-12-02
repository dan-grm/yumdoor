import 'web_renderer.dart';

/// Native apps have no web build to choose.
class PlatformWebRenderer implements WebRenderer {
  @override
  WebBuild? get running => null;

  @override
  bool get offersTrial => false;

  @override
  bool get trialOn => false;

  @override
  void setTrial({required bool on}) {}
}
