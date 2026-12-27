import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/saved_filter.dart';
import '../../domain/models/user_ref.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import '../common/user_avatar.dart';
import '../search/saved_filter_form.dart';
import '../search/search_providers.dart';

/// "Teilen mit": who the book in the editor is shared with. Every change
/// counts at once in the editor, which saves it.
class BookSharingPage extends ConsumerStatefulWidget {
  const BookSharingPage({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final List<UserRef> selected;
  final ValueChanged<List<UserRef>> onChanged;

  @override
  ConsumerState<BookSharingPage> createState() => _BookSharingPageState();
}

class _BookSharingPageState extends ConsumerState<BookSharingPage> {
  late final _selected = {for (final user in widget.selected) user.id};

  /// The other users of the space, `null` until loaded.
  List<UserRef>? _users;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final repository = ref.read(userRepositoryProvider);
      final users = await repository.users();
      final me = await repository.currentUserId();
      if (mounted) {
        setState(() => _users = users.where((user) => user.id != me).toList());
      }
    } on Failure catch (failure) {
      if (mounted) setState(() => _error = failure);
    }
  }

  /// The people the book can be shared with: the space's other users, and
  /// those it is shared with already, even if they are not listed any more.
  List<UserRef> _candidates() {
    final users = _users ?? const <UserRef>[];
    final known = {for (final user in users) user.id};
    return [
      ...users,
      for (final user in widget.selected)
        if (!known.contains(user.id)) user,
    ];
  }

  void _toggle(UserRef user) {
    setState(() {
      if (!_selected.remove(user.id)) _selected.add(user.id);
    });
    widget.onChanged([
      for (final user in _candidates())
        if (_selected.contains(user.id)) user,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final candidates = _candidates();
    return _ChoicePage(
      title: l10n.bookEditorSharedTitle,
      help: l10n.bookEditorSharedHelp,
      children: [
        if (_error case final error?)
          FailureView(error: error, onRetry: _load)
        else if (_users == null)
          const _Loading()
        else if (candidates.isEmpty)
          Text(
            l10n.bookEditorSharedEmpty,
            style: t.body.copyWith(color: t.inkMuted),
          )
        else
          for (final user in candidates)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: t.sage,
              value: _selected.contains(user.id),
              onChanged: (_) => _toggle(user),
              title: Row(
                spacing: t.space3,
                children: [
                  UserAvatar(
                    userId: user.id,
                    name: user.name.isEmpty ? user.username : user.name,
                    size: t.space6,
                  ),
                  Expanded(
                    child: Text(
                      user.name.isEmpty ? user.username : user.name,
                      style: t.label.copyWith(color: t.ink),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// What was chosen on the [BookSearchPage]: a saved search or none.
typedef BookSearchChoice = ({SavedFilter? search});

/// "Dynamisch": the saved search whose recipes the book in the editor holds
/// as well; a new one can be made here. Closes with the [BookSearchChoice] that was tapped.
class BookSearchPage extends ConsumerWidget {
  const BookSearchPage({super.key, required this.selected, this.original});

  final SavedFilter? selected;

  /// The search the book has now, offered even if it isn't shared with the
  /// user any more.
  final SavedFilter? original;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final saved = ref.watch(savedFiltersProvider);
    void choose(SavedFilter? search) =>
        Navigator.of(context).pop<BookSearchChoice>((search: search));
    Future<void> create() async {
      final created = await showNewSavedFilter(context, forBook: true);
      if (created != null && context.mounted) choose(created);
    }

    return _ChoicePage(
      title: l10n.bookEditorDynamicTitle,
      help: l10n.bookEditorDynamicHelp,
      children: switch (saved.value) {
        final all? => [
          _SearchChoice(
            label: l10n.bookEditorNoSearch,
            selected: selected == null,
            onTap: () => choose(null),
          ),
          for (final search in [
            ...all,
            if (original case final original?
                when !all.any((f) => f.id == original.id))
              original,
          ])
            _SearchChoice(
              label: search.name,
              selected: selected?.id == search.id,
              onTap: () => choose(search),
            ),
          OfflineDisabled(
            builder: (context, enabled) => ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: enabled,
              onTap: () => unawaited(create()),
              leading: Icon(
                Icons.add_rounded,
                color: enabled ? t.sage : t.inkMuted,
              ),
              title: Text(
                l10n.searchSavedNew,
                style: t.label.copyWith(color: enabled ? t.sage : t.inkMuted),
              ),
            ),
          ),
          if (all.isEmpty)
            Text(
              l10n.bookEditorNoSearches,
              style: t.caption.copyWith(color: t.inkMuted),
            ),
        ],
        null when saved.hasError => [
          FailureView(
            error: saved.error!,
            onRetry: () => ref.invalidate(savedFiltersProvider),
          ),
        ],
        null => const [_Loading()],
      },
    );
  }
}

/// A page to choose something for the book: back, [title], [help], then
/// [children].
class _ChoicePage extends StatelessWidget {
  const _ChoicePage({
    required this.title,
    required this.help,
    required this.children,
  });

  final String title;
  final String help;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: t.sizeWide),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                t.space5,
                t.space3,
                t.space5,
                t.space6 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Row(
                  spacing: t.space3,
                  children: [
                    RoundIconButton(
                      icon: Icons.arrow_back_rounded,
                      label: context.l10n.back,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: t.titleL.copyWith(color: t.ink),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: t.space3),
                Text(help, style: t.body.copyWith(color: t.inkMuted)),
                SizedBox(height: t.space3),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(context.tokens.space3),
    child: const LoadingIndicator(),
  );
}

/// One choice of the saved search: a radio-style row.
class _SearchChoice extends StatelessWidget {
  const _SearchChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: onTap,
        leading: Icon(
          selected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          color: selected ? t.sage : t.inkMuted,
        ),
        title: Text(label, style: t.label.copyWith(color: t.ink)),
      ),
    );
  }
}
