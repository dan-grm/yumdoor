import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/failures.dart';
import '../../design/components/filter_chips.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_picture.dart';
import '../../l10n/l10n.dart';
import '../../platform/image_picker/image_picker_service.dart';
import '../common/failure_view.dart';
import '../common/offline_disabled.dart';
import '../common/recipe_image.dart';
import 'editor_controller.dart';

const _tileWidth = 128.0;
const _tileHeight = 96.0;

/// Why a picture wasn't saved, in words.
String pictureFailureMessage(BuildContext context, Failure failure) {
  final l10n = context.l10n;
  return switch (failure) {
    // A proxy in front of Tandoor limits the size (docs/TANDOOR_API.md).
    ServerFailure(statusCode: 413) => l10n.editorImageServerTooLarge,
    // Uploads are switched off or the space is full.
    ServerFailure(statusCode: 400) => l10n.uploadRefused,
    UploadInterruptedFailure() => l10n.editorImageInterrupted,
    _ => failureMessage(
      context,
      failure,
      notFoundMessage: l10n.editorRecipeGone,
    ),
  };
}

/// What the user does with the picture at `index`.
enum PictureAction { crop, makeTitle, left, right, remove, retry }

/// The recipe's pictures at the top of the "Allgemein" tab: a row with the
/// title picture first and "＋" at the end. Tapping one opens its menu.
///
/// Changes are only made to the draft; saving sends them. Offline and while
/// saving nothing can be changed.
class PicturesArea extends StatelessWidget {
  const PicturesArea({
    super.key,
    required this.state,
    required this.enabled,
    required this.canUseCamera,
    required this.supportsDrop,
    required this.dragging,
    required this.reading,
    required this.rejected,
    required this.onAdd,
    required this.onAction,
  });

  final EditorState state;

  /// Whether the pictures can be changed: online and not saving.
  final bool enabled;
  final bool canUseCamera;
  final bool supportsDrop;

  /// Whether files are being dragged over the window.
  final bool dragging;

  /// How many chosen photos are still being read.
  final int reading;

  /// The files of the last choice that can't be used.
  final List<RejectedImage> rejected;
  final void Function({required bool camera}) onAdd;
  final void Function(DraftPicture picture, int index, PictureAction action)
  onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final pictures = state.pictures;
    final problems = {
      for (final image in rejected)
        switch (image.reason) {
          ImageRejection.notAnImage => l10n.editorImageNotAnImage,
          ImageRejection.tooLarge => l10n.editorImageTooLarge(
            image.maxBytes ~/ (1024 * 1024),
          ),
          ImageRejection.unreadable => l10n.editorImageUnreadable,
        },
      for (final (index, picture) in pictures.indexed)
        if (picture.failure case final failure?)
          l10n.pictureNotSaved(
            index + 1,
            pictureFailureMessage(context, failure),
          ),
    };
    final note = dragging
        ? l10n.editorImageDropRelease
        : state.picturesChanged && !state.saving
        ? l10n.picturesPending
        : pictures.isEmpty && supportsDrop && enabled
        ? l10n.editorImageDrop
        : null;
    TextStyle caption(Color color) => t.caption.copyWith(color: color);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.editorImage,
            style: caption(t.inkMuted).copyWith(fontWeight: t.label.fontWeight),
          ),
        ),
        SizedBox(height: t.space2),
        OfflineDisabled(
          // Only for its tooltip: [enabled] covers being offline.
          builder: (context, _) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            // The row reaches the edges of the screen while scrolling.
            clipBehavior: Clip.none,
            child: Row(
              spacing: t.space2,
              children: [
                for (final (index, picture) in pictures.indexed)
                  _Tile(
                    key: ValueKey(picture.id),
                    picture: picture,
                    index: index,
                    count: pictures.length,
                    onTap: enabled
                        ? () => unawaited(_openMenu(context, picture, index))
                        : null,
                  ),
                for (var i = 0; i < reading; i++)
                  _Frame(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: t.sage,
                        semanticsLabel: l10n.pictureReading,
                      ),
                    ),
                  ),
                _AddTile(
                  highlighted: dragging,
                  onTap: enabled ? () => unawaited(_add(context)) : null,
                ),
              ],
            ),
          ),
        ),
        for (final problem in problems) ...[
          SizedBox(height: t.space2),
          Semantics(
            liveRegion: true,
            child: Text(problem, style: caption(t.danger)),
          ),
        ],
        if (note != null) ...[
          SizedBox(height: t.space2),
          Text(note, style: caption(dragging ? t.sage : t.inkMuted)),
        ],
      ],
    );
  }

  /// Camera or library; without a camera right to the files.
  Future<void> _add(BuildContext context) async {
    if (!canUseCamera) return onAdd(camera: false);
    await _showMenu<bool>(
      context,
      items: [
        (true, Icons.photo_camera_outlined, context.l10n.editorImageTakePhoto),
        (false, Icons.photo_library_outlined, context.l10n.picturesPick),
      ],
      // Within the tap: browsers open the camera only then.
      onSelect: (camera) => onAdd(camera: camera),
    );
  }

  Future<void> _openMenu(
    BuildContext context,
    DraftPicture picture,
    int index,
  ) {
    final l10n = context.l10n;
    return _showMenu<PictureAction>(
      context,
      items: [
        if (picture.failure != null)
          (PictureAction.retry, Icons.refresh_rounded, l10n.retry),
        if (picture.isVisible)
          (PictureAction.crop, Icons.crop_rounded, l10n.cropTitle),
        if (index > 0) ...[
          (
            PictureAction.makeTitle,
            Icons.star_outline_rounded,
            l10n.pictureMakeTitle,
          ),
          (PictureAction.left, Icons.arrow_back_rounded, l10n.pictureLeft),
        ],
        if (index < state.pictures.length - 1)
          (PictureAction.right, Icons.arrow_forward_rounded, l10n.pictureRight),
        (
          PictureAction.remove,
          Icons.delete_outline_rounded,
          l10n.pictureRemove,
        ),
      ],
      danger: PictureAction.remove,
      onSelect: (action) => onAction(picture, index, action),
    );
  }
}

/// A sheet with [items] to choose from.
Future<void> _showMenu<T>(
  BuildContext context, {
  required List<(T, IconData, String)> items,
  required ValueChanged<T> onSelect,
  T? danger,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  useRootNavigator: true,
  isScrollControlled: true,
  builder: (context) {
    final t = context.tokens;
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, icon, label) in items)
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                iconColor: value == danger ? t.danger : t.ink,
                textColor: value == danger ? t.danger : t.ink,
                onTap: () {
                  Navigator.of(context).pop();
                  onSelect(value);
                },
              ),
          ],
        ),
      ),
    );
  },
);

class _Frame extends StatelessWidget {
  const _Frame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(t.radiusM),
      child: ColoredBox(
        color: t.sageSoft,
        child: SizedBox(width: _tileWidth, height: _tileHeight, child: child),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.picture,
    required this.index,
    required this.count,
    required this.onTap,
  });

  final DraftPicture picture;
  final int index;
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final failed = picture.failure != null;
    final progress = picture.progress;
    final icon = t.sizeTouch / 2 + t.space2;
    Widget sign(IconData data) => Center(
      child: Icon(data, size: icon, color: t.sage),
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      onTap: onTap,
      label: [
        l10n.picturePosition(index + 1, count),
        if (index == 0) l10n.pictureTitle,
        if (!picture.isVisible) l10n.editorImageImported,
      ].join(', '),
      child: _Frame(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (picture.upload case final upload?)
              Image.memory(
                upload.bytes,
                // A photo decoded at full size takes many MB.
                cacheHeight:
                    (2 * _tileHeight * MediaQuery.devicePixelRatioOf(context))
                        .round(),
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => sign(Icons.broken_image_outlined),
              )
            else if (picture.stored case final stored?)
              RecipeImage(
                url: stored.url,
                placeholder: sign(Icons.broken_image_outlined),
              )
            else
              // On another site, which only the server may ask.
              Padding(
                padding: EdgeInsets.all(t.space2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.cloud_download_outlined,
                      size: icon,
                      color: t.sage,
                    ),
                    Text(
                      picture.importUrl?.pathSegments.lastOrNull ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.caption.copyWith(color: t.inkMuted),
                    ),
                  ],
                ),
              ),
            if (index == 0)
              Align(
                alignment: Alignment.bottomLeft,
                child: _Badge(l10n.pictureTitle),
              ),
            if (failed)
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: EdgeInsets.all(t.space1),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: t.surface,
                      shape: const CircleBorder(),
                    ),
                    child: Icon(Icons.error_rounded, color: t.danger),
                  ),
                ),
              ),
            if (progress != null)
              ColoredBox(
                color: t.surface.withValues(alpha: 0.7),
                child: Center(
                  child: CircularProgressIndicator(
                    // Sent, but the server is still working on it.
                    value: progress <= 0 || progress >= 1 ? null : progress,
                    color: t.sage,
                    semanticsLabel: l10n.editorSaving,
                  ),
                ),
              ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap, excludeFromSemantics: true),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ExcludeSemantics(
      child: Container(
        margin: EdgeInsets.all(t.space1),
        padding: EdgeInsets.symmetric(horizontal: t.space2),
        decoration: ShapeDecoration(
          color: t.surface,
          shape: const StadiumBorder(),
        ),
        child: Text(text, style: t.caption.copyWith(color: t.ink)),
      ),
    );
  }
}

/// "＋" at the end of the row.
class _AddTile extends StatelessWidget {
  const _AddTile({required this.highlighted, required this.onTap});

  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onTap != null;
    return Tooltip(
      message: context.l10n.pictureAdd,
      child: Semantics(
        button: true,
        enabled: enabled,
        child: CustomPaint(
          painter: DashedOutlinePainter(
            color: highlighted
                ? t.sage
                : enabled
                ? t.controlBorder
                : t.line,
            radius: t.radiusM,
          ),
          child: Material(
            color: highlighted ? t.sageSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(t.radiusM),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: _tileWidth,
                height: _tileHeight,
                child: Icon(
                  Icons.add_rounded,
                  size: t.sizeTouch / 2 + t.space2,
                  color: enabled ? t.ink : t.inkMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
