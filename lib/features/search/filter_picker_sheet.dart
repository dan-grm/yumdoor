import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/components/buttons.dart';
import '../../design/components/search_field.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/load_more.dart';
import '../common/loading_indicator.dart';
import 'filter_name_chips.dart';
import 'search_providers.dart';

/// Share of the screen height the picker takes.
const _maxHeightFactor = 0.8;

/// Lets the user choose any number of foods or keywords, from a list of all of
/// them or by name, and returns their ids. [selected] are chosen already.
/// However the sheet is closed, the choice counts.
Future<Set<int>> showFilterPicker(
  BuildContext context, {
  required FilterKind kind,
  required Set<int> selected,
}) async {
  final t = context.tokens;
  final ids = ValueNotifier({...selected});
  await showModalBottomSheet<void>(
    context: context,
    // Above the main navigation, which the barrier covers too.
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: t.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(t.radiusL)),
    ),
    builder: (context) => _FilterPickerSheet(kind: kind, selected: ids),
  );
  return ids.value;
}

class _FilterPickerSheet extends ConsumerStatefulWidget {
  const _FilterPickerSheet({required this.kind, required this.selected});

  final FilterKind kind;
  final ValueNotifier<Set<int>> selected;

  @override
  ConsumerState<_FilterPickerSheet> createState() => _FilterPickerSheetState();
}

class _FilterPickerSheetState extends ConsumerState<_FilterPickerSheet> {
  final _controller = TextEditingController();
  Timer? _debounce;
  var _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, () => _search(text));
  }

  void _search(String text) {
    _debounce?.cancel();
    if (text.trim() != _query) setState(() => _query = text.trim());
  }

  void _toggle(int id) {
    final selected = widget.selected.value;
    widget.selected.value = selected.contains(id)
        ? ({...selected}..remove(id))
        : {...selected, id};
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final food = widget.kind == FilterKind.food;
    final provider = filterOptionsProvider(widget.kind, _query);
    final options = ref.watch(provider);

    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: media.size.height * _maxHeightFactor,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space4),
            child: ValueListenableBuilder(
              valueListenable: widget.selected,
              builder: (context, selected, _) => LayoutBuilder(
                builder: (context, constraints) {
                  // With the keyboard open on a small phone there is no room
                  // for the note, in landscape only for the search.
                  bool fits(double buttons) =>
                      constraints.maxHeight >=
                      media.textScaler.scale(t.sizeButton * buttons);
                  final roomy = fits(5.5);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (roomy) ...[
                        Semantics(
                          header: true,
                          child: Text(
                            food
                                ? l10n.pickerFoodTitle
                                : l10n.pickerKeywordTitle,
                            style: t.titleM.copyWith(color: t.ink),
                          ),
                        ),
                        SizedBox(height: t.space3),
                      ],
                      SearchField(
                        // Stays itself when the title above it goes.
                        key: const ValueKey('search'),
                        controller: _controller,
                        autofocus: true,
                        label: food
                            ? l10n.pickerFoodHint
                            : l10n.pickerKeywordHint,
                        hint: food
                            ? l10n.pickerFoodHint
                            : l10n.pickerKeywordHint,
                        clearLabel: l10n.searchClear,
                        onChanged: _onChanged,
                        onSubmitted: _search,
                      ),
                      if (roomy && selected.isNotEmpty)
                        // One row, so a long choice leaves room for the list.
                        Padding(
                          padding: EdgeInsets.only(top: t.space1),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              spacing: t.space2,
                              children: [
                                // The last one chosen first, where it shows.
                                for (final id in selected.toList().reversed)
                                  if (food)
                                    FoodFilterChip(
                                      key: ValueKey(id),
                                      id: id,
                                      onRemove: () => _toggle(id),
                                    )
                                  else
                                    KeywordFilterChip(
                                      key: ValueKey(id),
                                      id: id,
                                      onRemove: () => _toggle(id),
                                    ),
                              ],
                            ),
                          ),
                        ),
                      if (food && fits(7)) ...[
                        SizedBox(height: t.space2),
                        Text(
                          l10n.pickerFoodNote,
                          style: t.caption.copyWith(color: t.inkMuted),
                        ),
                      ],
                      SizedBox(height: t.space2),
                      Expanded(
                        child: switch (options) {
                          AsyncData(:final value) => _OptionList(
                            // From the top for another text.
                            key: ValueKey(_query),
                            options: value,
                            selected: selected,
                            onToggle: _toggle,
                            onLoadMore: () =>
                                ref.read(provider.notifier).loadMore(),
                          ),
                          AsyncError(:final error) => SingleChildScrollView(
                            child: FailureView(
                              error: error,
                              onRetry: () => ref.invalidate(provider),
                            ),
                          ),
                          _ => const LoadingIndicator(),
                        },
                      ),
                      if (roomy) ...[
                        SizedBox(height: t.space3),
                        PillButton(
                          label: l10n.pickerDone,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionList extends StatelessWidget {
  const _OptionList({
    super.key,
    required this.options,
    required this.selected,
    required this.onToggle,
    required this.onLoadMore,
  });

  final FilterOptionList options;
  final Set<int> selected;
  final ValueChanged<int> onToggle;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final items = options.items;
    if (items.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: t.space5),
        child: Text(
          context.l10n.pickerEmpty,
          textAlign: TextAlign.center,
          style: t.body.copyWith(color: t.inkMuted),
        ),
      );
    }
    return ListView.separated(
      // Room for the list instead of the keyboard once it is scrolled.
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: items.length + (options.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => Divider(height: 1, color: t.line),
      itemBuilder: (context, index) {
        if (index == items.length) {
          return LoadMore(
            key: ValueKey(items.length),
            failed: options.loadMoreError != null,
            onLoadMore: onLoadMore,
          );
        }
        final (:id, :name) = items[index];
        final chosen = selected.contains(id);
        return Semantics(
          checked: chosen,
          child: InkWell(
            onTap: () => onToggle(id),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: t.sizeTouch),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: t.space2,
                  vertical: t.space3,
                ),
                child: Row(
                  spacing: t.space2,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: t.bodyL.copyWith(
                          color: t.ink,
                          fontWeight: chosen ? t.label.fontWeight : null,
                        ),
                      ),
                    ),
                    if (chosen) Icon(Icons.check_rounded, color: t.sage),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
