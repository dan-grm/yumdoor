import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_page.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/saved_filter.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/offline_disabled.dart';
import '../editor/editor_field.dart';
import 'history_filters.dart';
import 'ingredient_filters.dart';
import 'search_providers.dart';
import 'search_results.dart';
import 'space_filters.dart';

/// The longest name Tandoor stores for a saved search.
const savedFilterNameLength = 128;

/// Why saving or changing a saved search failed. Tandoor answers a name
/// that another saved search in the space has, which the user may not see,
/// with a server error (docs/TANDOOR_API.md#saved-searches).
String savedFilterFailure(BuildContext context, Failure failure) {
  final l10n = context.l10n;
  return switch (failure) {
    ServerFailure(statusCode: 500) => l10n.searchSavedNameConflict,
    _ => l10n.searchSavedFailed(failureMessage(context, failure)),
  };
}

/// Opens the form for a new saved search, starting with what of [initial] can
/// be saved. Completes with the search once it is saved, `null` if the user
/// left without.
///
/// With [forBook] it is meant for a dynamic book, and the preview shows what
/// the book will hold: Tandoor looks for the text in the fields the user chose
/// there, by default the name, while Yumdoor's search page also finds
/// ingredients and keywords.
Future<SavedFilter?> showNewSavedFilter(
  BuildContext context, {
  RecipeQuery initial = const RecipeQuery(),
  bool forBook = false,
}) => pushAppPage<SavedFilter>(
  context,
  (_) => SavedFilterForm(initial: initial, forBook: forBook),
);

/// The form [showNewSavedFilter] opens: a name, a text and the filters of the
/// search page that Tandoor can store, with how many recipes that finds.
class SavedFilterForm extends ConsumerStatefulWidget {
  const SavedFilterForm({
    super.key,
    required this.initial,
    required this.forBook,
  });

  final RecipeQuery initial;
  final bool forBook;

  @override
  ConsumerState<SavedFilterForm> createState() => _SavedFilterFormState();
}

class _SavedFilterFormState extends ConsumerState<SavedFilterForm> {
  final _name = TextEditingController();
  late final _text = TextEditingController(text: _query.text);
  Timer? _debounce;

  /// The search, with the text as of the last pause in typing.
  late RecipeQuery _query = widget.initial.storable;

  /// Whether part of the current search can't be saved.
  late final bool _dropped =
      _query != widget.initial.copyWith(text: widget.initial.text.trim());

  var _checked = false;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _name.dispose();
    _text.dispose();
    super.dispose();
  }

  RecipeQuery get _current => _query.copyWith(text: _text.text.trim());

  void _show(RecipeQuery query) {
    // A filter sheet may answer after the form has gone.
    if (!mounted) return;
    _debounce?.cancel();
    setState(() => _query = query.copyWith(text: _text.text.trim()));
  }

  void _onTextChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, () => _show(_query));
    // For the error that there is nothing to search for.
    setState(() {});
  }

  Future<void> _addFilter(FilterKind kind) async {
    final add = await pickIngredientFilter(context, kind, _query);
    if (add != null && mounted) _show(add(_query));
  }

  /// What is wrong with the name; Tandoor allows each once.
  String? _nameError(BuildContext context) {
    final name = _name.text.trim();
    final saved = ref.read(savedFiltersProvider).value ?? const [];
    if (name.isEmpty) return context.l10n.searchSavedNameEmpty;
    if (saved.any((filter) => filter.name == name)) {
      return context.l10n.searchSavedNameTaken;
    }
    return null;
  }

  Future<void> _save() async {
    if (_busy) return;
    final query = _current;
    if (_nameError(context) != null || query.isEmpty) {
      setState(() => _checked = true);
      return;
    }
    final repository = ref.read(savedFilterRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final SavedFilter saved;
    try {
      saved = await repository.create(_name.text.trim(), query);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = savedFilterFailure(context, failure);
      });
      return;
    }
    container.invalidate(savedFiltersProvider);
    if (mounted) navigator.pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    // Loaded for the check that the name is new.
    ref.watch(savedFiltersProvider);
    final error =
        _error ??
        (_checked && _current.isEmpty ? l10n.searchSavedNoCriterion : null);
    return PopScope(
      canPop: !_busy,
      child: _Page(
        title: l10n.searchSavedNew,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            t.space5,
            t.space3,
            t.space5,
            t.space6 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            EditorField(
              label: l10n.searchSavedName,
              controller: _name,
              onChanged: (_) => setState(() => _error = null),
              error: _checked ? _nameError(context) : null,
              maxLength: savedFilterNameLength,
              enabled: !_busy,
            ),
            SizedBox(height: t.space3),
            EditorField(
              label: l10n.searchSavedTerm,
              controller: _text,
              onChanged: _onTextChanged,
              enabled: !_busy,
            ),
            SizedBox(height: t.space3),
            IgnorePointer(
              ignoring: _busy,
              child: Wrap(
                spacing: t.space2,
                children: selectedFirst([
                  ...ingredientFilterChips(
                    context,
                    query: _query,
                    onAdd: _addFilter,
                    onChange: _show,
                  ),
                  ...historyFilterChips(
                    context,
                    query: _query,
                    onChange: _show,
                  ),
                  ...spaceFilterChips(context, query: _query, onChange: _show),
                ]),
              ),
            ),
            if (_dropped) ...[
              SizedBox(height: t.space2),
              Text(
                l10n.searchSavedDropped,
                style: t.caption.copyWith(color: t.inkMuted),
              ),
            ],
            if (!_query.isEmpty) ...[
              SizedBox(height: t.space3),
              _Count(query: _query, forBook: widget.forBook, onChange: _show),
            ],
            SizedBox(height: t.space4),
            if (error != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(error, style: t.caption.copyWith(color: t.danger)),
              ),
              SizedBox(height: t.space2),
            ],
            OfflineDisabled(
              builder: (context, enabled) => PillButton(
                label: l10n.searchSavedSave,
                onPressed: enabled && !_busy ? () => unawaited(_save()) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How many recipes [query] finds; opens them.
class _Count extends ConsumerWidget {
  const _Count({
    required this.query,
    required this.forBook,
    required this.onChange,
  });

  final RecipeQuery query;
  final bool forBook;
  final ValueChanged<RecipeQuery> onChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final results = ref.watch(searchResultsProvider(query, forBook: forBook));
    final count = results.isLoading ? null : results.value?.totalCount;
    final text = Text(switch (count) {
      final count? => l10n.searchSavedPreview(count),
      null when results.isLoading => l10n.searchSavedCounting,
      null => l10n.searchSavedCountFailed,
    }, style: t.label.copyWith(color: count == null ? t.inkMuted : t.ink));
    // A failed count opens too: the page says why and can try again.
    final opens = count != 0 && !results.isLoading;
    return Semantics(
      liveRegion: true,
      button: opens,
      child: InkWell(
        borderRadius: BorderRadius.circular(t.radiusS),
        onTap: opens
            ? () => unawaited(
                pushAppPage<void>(
                  context,
                  (_) => _PreviewPage(
                    query: query,
                    forBook: forBook,
                    onChange: onChange,
                  ),
                ),
              )
            : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: t.sizeTouch),
          child: Row(
            children: [
              Expanded(child: text),
              if (opens) Icon(Icons.chevron_right_rounded, color: t.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// The recipes the new search finds. Their order is saved with it, so
/// changing it here goes to the form through [onChange].
class _PreviewPage extends StatefulWidget {
  const _PreviewPage({
    required this.query,
    required this.forBook,
    required this.onChange,
  });

  final RecipeQuery query;
  final bool forBook;
  final ValueChanged<RecipeQuery> onChange;

  @override
  State<_PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends State<_PreviewPage> {
  late var _query = widget.query;

  @override
  Widget build(BuildContext context) => _Page(
    title: context.l10n.searchSavedPreviewTitle,
    child: SearchResultsView(
      query: _query,
      forBook: widget.forBook,
      onChange: (query) {
        setState(() => _query = query);
        widget.onChange(query);
      },
    ),
  );
}

/// Back and [title] above [child].
class _Page extends StatelessWidget {
  const _Page({required this.title, required this.child});

  final String title;
  final Widget child;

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(t.space5, t.space3, t.space5, 0),
                  child: Row(
                    spacing: t.space3,
                    children: [
                      RoundIconButton(
                        icon: Icons.arrow_back_rounded,
                        label: context.l10n.back,
                        onPressed: () =>
                            unawaited(Navigator.of(context).maybePop()),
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
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
