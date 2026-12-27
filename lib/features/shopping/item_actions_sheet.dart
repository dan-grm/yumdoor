import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../domain/services/shopping_items.dart';
import '../../domain/services/shopping_list_groups.dart';
import '../../l10n/l10n.dart';
import '../common/app_sheet.dart';
import '../common/failure_view.dart';
import 'shopping_providers.dart';
import 'staples_providers.dart';

/// What can be done with a row of the shopping list.
enum ItemAction {
  edit,

  /// Tag the food as usually at home, or take the tag away.
  tag,
  untag,
  delete,
  notFood,
}

/// The menu of [row], shown as [name]: edit (open rows only), whether the food
/// is usually at home, delete, and "Kein Lebensmittel" once it is known that
/// its food is in no recipe (last, so the others don't move when it shows up);
/// for a food in recipes, the sheet says why it is missing.
Future<ItemAction?> showItemActions(
  BuildContext context,
  ShoppingListRow row, {
  required String name,
}) => showAppSheet<ItemAction>(
  context,
  tall: false,
  builder: (context) => _ItemActionsSheet(row: row, name: name),
);

class _ItemActionsSheet extends ConsumerWidget {
  const _ItemActionsSheet({required this.row, required this.name});

  final ShoppingListRow row;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final kind = ref.watch(shoppingFoodKindProvider(row.food.id)).value;
    final tagged = ref.watch(foodOnHandProvider(row.food.id));
    void close(ItemAction action) => Navigator.of(context).pop(action);

    Widget option(String label, ItemAction action) => InkWell(
      onTap: () => close(action),
      borderRadius: BorderRadius.circular(t.radiusM),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: t.sizeTouch),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(label, style: t.body.copyWith(color: t.ink)),
        ),
      ),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(name, style: t.titleS.copyWith(color: t.ink)),
            ),
            SizedBox(height: t.space2),
            // A checked entry would get a new completion time.
            if (row.completedAt == null)
              option(l10n.shoppingEdit, ItemAction.edit),
            SwitchListTile(
              // Off and disabled until it is known.
              value: tagged.value ?? false,
              onChanged: tagged.hasValue
                  ? (on) => close(on ? ItemAction.tag : ItemAction.untag)
                  : null,
              title: Text(
                l10n.staplesTitle,
                style: t.body.copyWith(color: t.ink),
              ),
              subtitle: switch (tagged) {
                AsyncError(:final error, isLoading: false) => Text(
                  failureMessage(context, error),
                  style: t.caption.copyWith(color: t.inkMuted),
                ),
                _ => null,
              },
              contentPadding: EdgeInsets.zero,
              activeThumbColor: t.onSage,
              activeTrackColor: t.sage,
            ),
            option(l10n.shoppingDelete, ItemAction.delete),
            if (kind == ShoppingFoodKind.unused)
              option(l10n.shoppingNotFood, ItemAction.notFood),
            if (kind == ShoppingFoodKind.inRecipes) ...[
              SizedBox(height: t.space2),
              Text(
                l10n.shoppingNotFoodInRecipes(name),
                style: t.caption.copyWith(color: t.inkMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
