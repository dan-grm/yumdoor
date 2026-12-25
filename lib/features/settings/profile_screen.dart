import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/platform_providers.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/image_upload.dart';
import '../../l10n/l10n.dart';
import '../../platform/image_picker/image_picker_service.dart';
import '../common/crop_screen.dart';
import '../common/failure_view.dart';
import '../common/offline_disabled.dart';
import '../common/up_scope.dart';
import '../common/user_avatar.dart';
import 'link_row.dart';
import 'settings_providers.dart';
import 'settings_screen.dart';

/// Where [ProfileScreen] is.
const profilePath = '$settingsPath/profile';

/// The side of an uploaded profile picture in pixels.
const _pictureSide = 512;

/// How large the picture is shown here.
const _shownSize = 160.0;

/// The platform couldn't cut the photo.
class _UnreadableImage implements Exception {
  const _UnreadableImage();
}

/// The user's profile picture, to change or remove. Others in the space see
/// it next to what the user cooked.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  /// While something is being saved: how much is sent, `null` if unknown.
  double? _progress;
  var _saving = false;
  String? _error;

  /// A photo was chosen; reading and shrinking it takes a moment.
  void _onReading() {
    if (!mounted) return;
    setState(() {
      _saving = true;
      _progress = null;
    });
  }

  Future<void> _change({required bool camera}) async {
    final picker = ref.read(imagePickerServiceProvider);
    // First thing in the tap: browsers require it.
    final picked = camera
        ? await picker.pickFromCamera(onReading: _onReading)
        : await picker.pickFile(onReading: _onReading);
    if (!mounted) return;
    setState(() => _saving = false);
    if (picked == null) return;
    final l10n = context.l10n;
    switch (picked) {
      case RejectedImage(:final reason, :final maxBytes):
        setState(
          () => _error = switch (reason) {
            ImageRejection.notAnImage => l10n.editorImageNotAnImage,
            ImageRejection.tooLarge => l10n.editorImageTooLarge(
              maxBytes ~/ (1024 * 1024),
            ),
            ImageRejection.unreadable => l10n.editorImageUnreadable,
          },
        );
      case PickedImage(:final bytes):
        setState(() => _error = null);
        final area = await showCropScreen(
          context,
          bytes: bytes,
          aspect: 1,
          circle: true,
        );
        if (area == null || !mounted) return;
        await _save(() async {
          final picture = await ref
              .read(imageProcessorProvider)
              .process(bytes, crop: area, maxSide: _pictureSide);
          if (picture == null) throw const _UnreadableImage();
          await ref
              .read(userPictureRepositoryProvider)
              .setOwn(
                ImageUpload(
                  bytes: picture.bytes,
                  fileName: picture.mimeType == 'image/jpeg'
                      ? 'avatar.jpg'
                      : 'avatar.png',
                  mimeType: picture.mimeType,
                ),
                onProgress: (progress) {
                  if (mounted) setState(() => _progress = progress);
                },
              );
        });
    }
  }

  Future<void> _remove() =>
      _save(() => ref.read(userPictureRepositoryProvider).removeOwn());

  Future<void> _save(Future<void> Function() task) async {
    setState(() {
      _saving = true;
      _progress = null;
      _error = null;
    });
    // Leaving the screen doesn't stop it; the new picture shows all the same.
    final container = ProviderScope.containerOf(context, listen: false);
    Object? failure;
    try {
      await task();
    } on Object catch (error) {
      failure = error;
    }
    container.invalidate(userPicturesProvider);
    if (!mounted) return;
    final l10n = context.l10n;
    setState(() {
      _saving = false;
      _error = switch (failure) {
        null => null,
        final failure => l10n.profileNotSaved(switch (failure) {
          ServerFailure(statusCode: 413) => l10n.editorImageServerTooLarge,
          // Uploads are switched off or the space is full.
          ServerFailure(statusCode: 400) => l10n.uploadRefused,
          UploadInterruptedFailure() => l10n.editorImageInterrupted,
          Failure() => failureMessage(context, failure),
          // The browser gave up on the photo, e.g. for lack of memory.
          _ => l10n.editorImageUnreadable,
        }),
      };
    });
  }

  /// Camera or library, where there is a camera.
  Future<void> _choose() async {
    if (!ref.read(imagePickerServiceProvider).canUseCamera) {
      return _change(camera: false);
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final camera in [true, false])
              ListTile(
                leading: Icon(
                  camera ? Icons.photo_camera_outlined : Icons.image_outlined,
                ),
                title: Text(
                  camera
                      ? context.l10n.editorImageTakePhoto
                      : context.l10n.editorImagePick,
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  unawaited(_change(camera: camera));
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Back to the settings if they led here, instead of opening them again.
  void _openSettings() {
    final below = GoRouter.of(context)
        .routerDelegate
        .currentConfiguration
        .matches
        .reversed
        .skip(1)
        .firstOrNull;
    if (below?.matchedLocation == settingsPath) {
      context.pop();
    } else {
      unawaited(context.push(settingsPath));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final accountState = ref.watch(currentAccountProvider);
    final account = accountState.value;
    final pictures = ref.watch(userPicturesProvider);
    // Loaded, but there are none for this user to see.
    final guest = pictures.hasValue && pictures.value == null;
    final hasPicture =
        account != null && (pictures.value?.containsKey(account.id) ?? false);
    final error = _error;
    return UpScope(
      onUp: () => context.go(settingsPath),
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: t.sizeWide),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  t.space5,
                  t.space3,
                  t.space5,
                  t.space6,
                ),
                children: [
                  Row(
                    children: [
                      RoundIconButton(
                        icon: Icons.arrow_back_rounded,
                        label: l10n.back,
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go(settingsPath),
                      ),
                      SizedBox(width: t.space3),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            l10n.profileTitle,
                            style: t.titleL.copyWith(color: t.ink),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: t.space6),
                  Center(
                    child: SizedBox.square(
                      dimension: _shownSize,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          UserAvatar(
                            userId: account?.id,
                            name: account?.name ?? '',
                            size: _shownSize,
                          ),
                          if (_saving)
                            CircularProgressIndicator(
                              value: _progress,
                              color: t.sage,
                              semanticsLabel: l10n.editorSaving,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (account != null && account.name.isNotEmpty) ...[
                    SizedBox(height: t.space4),
                    Text(
                      account.name,
                      textAlign: TextAlign.center,
                      style: t.titleM.copyWith(color: t.ink),
                    ),
                  ],
                  if (accountState.hasError && account == null) ...[
                    SizedBox(height: t.space3),
                    FailureView(
                      error: accountState.error!,
                      onRetry: () => ref.invalidate(currentAccountProvider),
                    ),
                  ],
                  if (error != null) ...[
                    SizedBox(height: t.space3),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        textAlign: TextAlign.center,
                        style: t.body.copyWith(color: t.danger),
                      ),
                    ),
                  ],
                  SizedBox(height: t.space4),
                  OfflineDisabled(
                    builder: (context, online) {
                      final enabled =
                          online && !_saving && account != null && !guest;
                      return Column(
                        spacing: t.space3,
                        children: [
                          PillButton(
                            label: l10n.profileChange,
                            icon: Icons.photo_camera_outlined,
                            kind: PillButtonKind.secondary,
                            compact: true,
                            onPressed: enabled
                                ? () => unawaited(_choose())
                                : null,
                          ),
                          if (hasPicture)
                            PillButton(
                              label: l10n.profileRemove,
                              icon: Icons.delete_outline_rounded,
                              kind: PillButtonKind.secondary,
                              compact: true,
                              onPressed: enabled
                                  ? () => unawaited(_remove())
                                  : null,
                            ),
                        ],
                      );
                    },
                  ),
                  SizedBox(height: t.space4),
                  Text(
                    guest ? l10n.profileGuest : l10n.profileNote,
                    textAlign: TextAlign.center,
                    style: t.caption.copyWith(color: t.inkMuted),
                  ),
                  SizedBox(height: t.space6),
                  // The start screen's picture leads here; the rest of the
                  // settings is one tap further.
                  LinkRow(label: l10n.settingsTitle, onTap: _openSettings),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
