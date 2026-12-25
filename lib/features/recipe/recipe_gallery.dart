import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_picture.dart';
import '../../l10n/l10n.dart';
import '../common/recipe_image.dart';

/// The recipe's pictures at the top of its screen: swiped through, with
/// "1 / 3" if there are several. Tapping one opens it on the full screen.
class RecipeGallery extends StatefulWidget {
  const RecipeGallery({
    super.key,
    required this.pictures,
    required this.placeholder,
  });

  final List<RecipePicture> pictures;
  final Widget placeholder;

  @override
  State<RecipeGallery> createState() => _RecipeGalleryState();
}

class _RecipeGalleryState extends State<RecipeGallery> {
  final _pages = PageController();
  var _shown = 0;

  @override
  void didUpdateWidget(RecipeGallery old) {
    super.didUpdateWidget(old);
    // Pictures were removed meanwhile; the view moves by itself.
    if (_shown >= widget.pictures.length) {
      _shown = widget.pictures.isEmpty ? 0 : widget.pictures.length - 1;
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final shown = await Navigator.of(context, rootNavigator: true).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) =>
            _FullScreen(pictures: widget.pictures, start: _shown),
      ),
    );
    if (shown != null && mounted && _pages.hasClients) _pages.jumpToPage(shown);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final pictures = widget.pictures;
    if (pictures.isEmpty) return widget.placeholder;
    final many = pictures.length > 1;
    void turn(int by) => unawaited(
      _pages.animateToPage(
        _shown + by,
        duration: kThemeAnimationDuration,
        curve: Curves.easeInOut,
      ),
    );
    return Semantics(
      container: true,
      image: true,
      button: true,
      label: l10n.pictureOpen,
      value: many ? l10n.picturePosition(_shown + 1, pictures.length) : null,
      increasedValue: many && _shown < pictures.length - 1
          ? l10n.picturePosition(_shown + 2, pictures.length)
          : null,
      decreasedValue: many && _shown > 0
          ? l10n.picturePosition(_shown, pictures.length)
          : null,
      onTap: () => unawaited(_open()),
      onIncrease: many && _shown < pictures.length - 1 ? () => turn(1) : null,
      onDecrease: many && _shown > 0 ? () => turn(-1) : null,
      child: ExcludeSemantics(
        child: Stack(
          fit: StackFit.expand,
          children: [
            _Pages(
              controller: _pages,
              count: pictures.length,
              onPage: (page) => setState(() => _shown = page),
              builder: (index) => GestureDetector(
                // Also where a picture couldn't be loaded.
                behavior: HitTestBehavior.opaque,
                onTap: () => unawaited(_open()),
                child: RecipeImage(
                  url: pictures[index].url,
                  placeholder: widget.placeholder,
                ),
              ),
            ),
            if (many)
              Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: EdgeInsets.all(t.space3),
                  child: _Position(shown: _shown, count: pictures.length),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A [PageView] that can also be dragged with a mouse.
class _Pages extends StatelessWidget {
  const _Pages({
    required this.controller,
    required this.count,
    required this.onPage,
    required this.builder,
    this.locked = false,
  });

  final PageController controller;
  final int count;
  final ValueChanged<int> onPage;
  final Widget Function(int index) builder;

  /// Whether swiping is off, e.g. while a picture is enlarged.
  final bool locked;

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context)
        .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
    child: PageView.builder(
      controller: controller,
      itemCount: count,
      onPageChanged: onPage,
      physics: locked || count < 2
          ? const NeverScrollableScrollPhysics()
          : null,
      itemBuilder: (context, index) => builder(index),
    ),
  );
}

/// "1 / 3".
class _Position extends StatelessWidget {
  const _Position({required this.shown, required this.count});

  final int shown;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: t.space3, vertical: t.space1),
      decoration: ShapeDecoration(
        color: t.surface,
        shape: const StadiumBorder(),
      ),
      child: Text(
        '${shown + 1} / $count',
        style: t.caption.copyWith(color: t.ink),
      ),
    );
  }
}

/// The pictures as large as the screen, to zoom into. Pops the index of the
/// one shown last.
class _FullScreen extends StatefulWidget {
  const _FullScreen({required this.pictures, required this.start});

  final List<RecipePicture> pictures;
  final int start;

  @override
  State<_FullScreen> createState() => _FullScreenState();
}

class _FullScreenState extends State<_FullScreen> {
  late final _pages = PageController(initialPage: widget.start);
  late var _shown = widget.start;
  final _zoom = TransformationController();
  var _zoomed = false;
  var _fingers = 0;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() {
      final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
      if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  void _setFingers(int fingers) {
    final pinchedBefore = _fingers > 1;
    _fingers = fingers < 0 ? 0 : fingers;
    if (_fingers > 1 != pinchedBefore) setState(() {});
  }

  void _turn(int by) => unawaited(
    _pages.animateToPage(
      _shown + by,
      duration: kThemeAnimationDuration,
      curve: Curves.easeInOut,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final count = widget.pictures.length;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerDown: (_) => _setFingers(_fingers + 1),
            onPointerUp: (_) => _setFingers(_fingers - 1),
            onPointerCancel: (_) => _setFingers(_fingers - 1),
            child: _Pages(
              controller: _pages,
              count: count,
              // Two fingers zoom, and one moves an enlarged picture.
              locked: _zoomed || _fingers > 1,
              onPage: (page) {
                _zoom.value = Matrix4.identity();
                setState(() => _shown = page);
              },
              builder: (index) => Semantics(
                image: true,
                label: l10n.picturePosition(index + 1, count),
                child: InteractiveViewer(
                  transformationController: index == _shown ? _zoom : null,
                  panEnabled: _zoomed,
                  minScale: 1,
                  maxScale: 5,
                  child: RecipeImage(
                    url: widget.pictures[index].url,
                    fit: BoxFit.contain,
                    placeholder: Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        size: t.sizeButton,
                        color: t.sage,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(t.space4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: RoundIconButton(
                      icon: Icons.close_rounded,
                      label: l10n.pictureClose,
                      onPressed: () => Navigator.of(context).pop(_shown),
                    ),
                  ),
                  if (count > 1)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: t.space3,
                      children: [
                        RoundIconButton(
                          icon: Icons.chevron_left_rounded,
                          label: l10n.picturePrevious,
                          onPressed: _shown > 0 ? () => _turn(-1) : null,
                        ),
                        _Position(shown: _shown, count: count),
                        RoundIconButton(
                          icon: Icons.chevron_right_rounded,
                          label: l10n.pictureNext,
                          onPressed: _shown < count - 1 ? () => _turn(1) : null,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
