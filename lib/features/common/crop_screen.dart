import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import 'loading_indicator.dart';

/// The shape recipe pictures are cropped to: that of the header of the recipe
/// screen on a phone.
const recipePictureAspect = 390 / 200;

/// Lets the user choose a part of the image [bytes] with [aspect] (width by
/// height) by moving and zooming it, shown round if [circle]. Returns it in
/// fractions of the image, `null` if the user cancels.
Future<Rect?> showCropScreen(
  BuildContext context, {
  required Uint8List bytes,
  required double aspect,
  bool circle = false,
}) => Navigator.of(context, rootNavigator: true).push<Rect>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (context) =>
        _CropScreen(bytes: bytes, aspect: aspect, circle: circle),
  ),
);

class _CropScreen extends StatefulWidget {
  const _CropScreen({
    required this.bytes,
    required this.aspect,
    required this.circle,
  });

  final Uint8List bytes;
  final double aspect;
  final bool circle;

  @override
  State<_CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<_CropScreen> {
  static const _maxZoom = 5.0;
  static const _lowHeight = 480.0;

  final _view = TransformationController();
  ui.Image? _image;
  var _failed = false;

  /// The frame's size when the image was last placed in it.
  Size? _frame;

  @override
  void initState() {
    super.initState();
    unawaited(_decode());
  }

  Future<void> _decode() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.bytes);
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      if (mounted) {
        setState(() => _image = image);
      } else {
        image.dispose();
      }
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _view.dispose();
    _image?.dispose();
    super.dispose();
  }

  /// The image's size when it just covers [frame].
  Size _covering(ui.Image image, Size frame) {
    final scale = math.max(
      frame.width / image.width,
      frame.height / image.height,
    );
    return Size(image.width * scale, image.height * scale);
  }

  double get _zoom => _view.value.getMaxScaleOnAxis();

  /// Shows [center], in fractions of the image, in the middle of the frame,
  /// as far as the image reaches.
  void _show(Offset center, double zoom) {
    final frame = _frame!;
    final size = _covering(_image!, frame) * zoom;
    final x = (frame.width / 2 - center.dx * size.width).clamp(
      // Rounding can leave the image a hair smaller than the frame.
      math.min<double>(0, frame.width - size.width),
      0.0,
    );
    final y = (frame.height / 2 - center.dy * size.height).clamp(
      math.min<double>(0, frame.height - size.height),
      0.0,
    );
    _view.value = Matrix4.identity()
      ..translateByDouble(x, y, 0, 1)
      ..scaleByDouble(zoom, zoom, 1, 1);
  }

  /// What the frame shows, in fractions of the image.
  Rect _area() {
    final frame = _frame!;
    final size = _covering(_image!, frame);
    final from = _view.toScene(Offset.zero);
    final to = _view.toScene(frame.bottomRight(Offset.zero));
    return Rect.fromLTRB(
      from.dx / size.width,
      from.dy / size.height,
      to.dx / size.width,
      to.dy / size.height,
    ).intersect(const Rect.fromLTWH(0, 0, 1, 1));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final image = _image;
    // A phone held sideways has room for little more than the picture.
    final low = MediaQuery.sizeOf(context).height < _lowHeight;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(t.space5),
          child: Column(
            spacing: t.space4,
            children: [
              if (!low)
                Semantics(
                  header: true,
                  child: Text(
                    l10n.cropTitle,
                    style: t.titleM.copyWith(color: t.ink),
                  ),
                ),
              Expanded(
                child: image != null
                    ? LayoutBuilder(
                        builder: (context, constraints) =>
                            Center(child: _cropper(image, constraints.biggest)),
                      )
                    : _failed
                    ? Center(
                        child: Text(
                          l10n.editorImageUnreadable,
                          textAlign: TextAlign.center,
                          style: t.body.copyWith(color: t.danger),
                        ),
                      )
                    : const LoadingIndicator(),
              ),
              if (image != null) ...[
                if (!low)
                  Text(
                    l10n.cropHint,
                    textAlign: TextAlign.center,
                    style: t.caption.copyWith(color: t.inkMuted),
                  ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: t.sizeWide / 2),
                  child: ValueListenableBuilder(
                    valueListenable: _view,
                    builder: (context, _, _) => Slider(
                      min: 1,
                      max: _maxZoom,
                      value: _zoom.clamp(1, _maxZoom),
                      activeColor: t.sage,
                      inactiveColor: t.line,
                      semanticFormatterCallback: (value) =>
                          '${l10n.cropZoom} ${(value * 100).round()} %',
                      onChanged: (zoom) {
                        if (_frame != null) _show(_area().center, zoom);
                      },
                    ),
                  ),
                ),
              ],
              Row(
                spacing: t.space3,
                children: [
                  Expanded(
                    child: PillButton(
                      label: l10n.editorCancel,
                      kind: PillButtonKind.secondary,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  Expanded(
                    child: PillButton(
                      label: l10n.cropApply,
                      onPressed: image == null
                          ? null
                          : () {
                              if (_frame == null) return;
                              Navigator.of(context).pop(_area());
                            },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cropper(ui.Image image, Size space) {
    final t = context.tokens;
    final width = math.min(space.width, space.height * widget.aspect);
    final frame = Size(width, width / widget.aspect);
    if (frame.isEmpty) return const SizedBox.shrink();
    if (_frame != frame) {
      // First shown, or the phone was turned: keep what was in the middle.
      final center = _frame == null ? const Offset(0.5, 0.5) : _area().center;
      final zoom = _frame == null ? 1.0 : _zoom;
      _frame = frame;
      // Not while building; the slider listens to it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _show(center, zoom);
      });
    }
    final size = _covering(image, frame);
    return Semantics(
      image: true,
      label: context.l10n.cropImage,
      child: Container(
        width: frame.width,
        height: frame.height,
        clipBehavior: Clip.antiAlias,
        decoration: ShapeDecoration(
          color: t.surfaceSunken,
          shape: widget.circle
              ? const CircleBorder()
              : RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(t.radiusM),
                ),
        ),
        child: InteractiveViewer(
          transformationController: _view,
          constrained: false,
          minScale: 1,
          maxScale: _maxZoom,
          child: SizedBox.fromSize(
            size: size,
            child: RawImage(image: image, fit: BoxFit.fill),
          ),
        ),
      ),
    );
  }
}
