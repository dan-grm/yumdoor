import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../design/design.dart';
import 'recipe_image.dart';

part 'user_avatar.g.dart';

/// Where the profile pictures of the space's users are, by user id. Loaded
/// once and shared by every place that shows a user; a failure leaves the
/// initials. `null` for guests, who may not see them.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<Map<int, Uri>?> userPictures(Ref ref) {
  ref.listen(isOfflineProvider, (was, offline) {
    if (was == true && !offline) ref.invalidateSelf();
  });
  return ref.watch(userPictureRepositoryProvider).pictures();
}

Duration? _noRetry(int retryCount, Object error) => null;

/// The first letters of the first and the last word of [name]; empty for an
/// empty name.
String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  String first(String word) =>
      word.isEmpty ? '' : word.characters.first.toUpperCase();
  return words.length > 1
      ? first(words.first) + first(words.last)
      : first(words.first);
}

/// A user's profile picture, round; without one, the initials of [name]. Only
/// decoration: whoever shows it names the user next to it.
class UserAvatar extends ConsumerWidget {
  const UserAvatar({
    super.key,
    required this.userId,
    required this.name,
    required this.size,
  });

  final int? userId;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final picture = ref.watch(userPicturesProvider).value?[userId];
    final initials = initialsOf(name);
    // Fits the circle however large the text is set.
    final fontSize = size * (initials.characters.length > 1 ? 0.4 : 0.5);
    final placeholder = Center(
      child: initials.isEmpty
          ? Icon(Icons.person_outline_rounded, size: size / 2, color: t.sage)
          : Text(
              initials,
              textScaler: TextScaler.noScaling,
              style: t.titleS.copyWith(color: t.sage, fontSize: fontSize),
            ),
    );
    return ExcludeSemantics(
      child: ClipOval(
        child: ColoredBox(
          color: t.sageSoft,
          child: SizedBox.square(
            dimension: size,
            child: picture == null
                ? placeholder
                : RecipeImage(url: picture, placeholder: placeholder),
          ),
        ),
      ),
    );
  }
}
