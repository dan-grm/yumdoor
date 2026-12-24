import 'dart:async';

import 'package:flutter/material.dart';

import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';

/// How far down, as a share of its height, a [_GuardedSheet] has to be
/// dragged to close, and how fast (px/s) a flick has to be instead.
const _closeShare = 0.4;
const _closeVelocity = 700.0;

/// The least height of a sheet, in touch targets at the normal text size,
/// that keeps its footer in view; in a lower one it scrolls with the rest.
const _footerMinTargets = 5;

const _settleDuration = Duration(milliseconds: 200);

/// A bottom sheet of the editor that grows with its content and stays above
/// the keyboard.
///
/// With [guarded], also dragging it down respects a [PopScope] in the
/// sheet, which Flutter's own sheet closes without asking; the sheet then
/// lies above the main navigation, too.
Future<T?> showEditorSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool guarded = false,
}) {
  final t = context.tokens;
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(t.radiusL)),
  );
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: guarded,
    useSafeArea: guarded,
    enableDrag: !guarded,
    showDragHandle: !guarded,
    // The guarded one draws itself, to move with the finger.
    backgroundColor: guarded ? Colors.transparent : t.surface,
    elevation: guarded ? 0 : null,
    shape: shape,
    builder: guarded
        ? (context) => _GuardedSheet(
            shape: shape,
            child: Builder(builder: builder),
          )
        : builder,
  );
}

/// The surface of a sheet with a drag handle, closed by dragging it down
/// through [Navigator.maybePop].
class _GuardedSheet extends StatefulWidget {
  const _GuardedSheet({required this.shape, required this.child});

  final ShapeBorder shape;
  final Widget child;

  @override
  State<_GuardedSheet> createState() => _GuardedSheetState();
}

class _GuardedSheetState extends State<_GuardedSheet>
    with SingleTickerProviderStateMixin {
  /// How far the sheet is dragged down, in px.
  late final _offset = AnimationController.unbounded(vsync: this);

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  void _settle() => unawaited(
    _offset.animateTo(0, duration: _settleDuration, curve: Curves.easeOut),
  );

  void _dragged(DragUpdateDetails details) {
    final offset = _offset.value + details.delta.dy;
    _offset.value = offset < 0 ? 0 : offset;
  }

  void _released(DragEndDetails details) {
    final height = context.size?.height ?? 0;
    final close =
        details.velocity.pixelsPerSecond.dy > _closeVelocity ||
        _offset.value > height * _closeShare;
    final blocked =
        ModalRoute.of(context)?.popDisposition == RoutePopDisposition.doNotPop;
    // A closing sheet slides out from where it is.
    if (!close || blocked) _settle();
    if (close) unawaited(Navigator.of(context).maybePop());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GestureDetector(
      excludeFromSemantics: true,
      onVerticalDragUpdate: _dragged,
      onVerticalDragEnd: _released,
      onVerticalDragCancel: _settle,
      child: AnimatedBuilder(
        animation: _offset,
        builder: (context, child) =>
            Transform.translate(offset: Offset(0, _offset.value), child: child),
        child: Material(
          color: t.surface,
          shape: widget.shape,
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // As Material's drag handle.
              SizedBox(
                height: t.sizeTouch,
                child: Center(
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: t.inkMuted,
                      shape: const StadiumBorder(),
                    ),
                    child: SizedBox(width: t.space8, height: t.space1),
                  ),
                ),
              ),
              Flexible(child: widget.child),
            ],
          ),
        ),
      ),
    );
  }
}

/// The frame of an editor sheet: [title], then [children], scrolling when
/// the keyboard leaves too little room. The [footer] stays in view below
/// them unless that leaves hardly any room for them. An [info] text is hidden until the button next to the title is
/// tapped.
class EditorSheetFrame extends StatefulWidget {
  const EditorSheetFrame({
    super.key,
    required this.title,
    required this.children,
    this.info,
    this.footer,
  });

  final String title;
  final List<Widget> children;
  final String? info;
  final Widget? footer;

  @override
  State<EditorSheetFrame> createState() => _EditorSheetFrameState();
}

class _EditorSheetFrameState extends State<EditorSheetFrame> {
  var _showInfo = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final info = widget.info;
    final footer = widget.footer;
    final title = Semantics(
      header: true,
      child: Text(widget.title, style: t.titleM.copyWith(color: t.ink)),
    );
    Widget content({Widget? footer}) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: t.space4,
        children: [
          if (info == null)
            title
          else
            Row(
              spacing: t.space2,
              children: [
                Expanded(child: title),
                Semantics(
                  expanded: _showInfo,
                  child: RoundIconButton(
                    icon: Icons.info_outline_rounded,
                    label: context.l10n.sheetInfo,
                    selected: _showInfo,
                    onPressed: () => setState(() => _showInfo = !_showInfo),
                  ),
                ),
              ],
            ),
          if (info != null && _showInfo)
            Semantics(
              liveRegion: true,
              child: Text(info, style: t.body.copyWith(color: t.inkMuted)),
            ),
          ...widget.children,
          ?footer,
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: footer == null
            ? content()
            : LayoutBuilder(
                builder: (context, constraints) {
                  final pinned =
                      constraints.maxHeight >=
                      MediaQuery.textScalerOf(context)
                          .scale(t.sizeTouch * _footerMinTargets);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(child: content(footer: pinned ? null : footer)),
                      if (pinned)
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            t.space5,
                            t.space2,
                            t.space5,
                            t.space4,
                          ),
                          child: footer,
                        ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}
