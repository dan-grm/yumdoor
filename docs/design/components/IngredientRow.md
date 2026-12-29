# IngredientRow

An ingredient with a tick-off circle and its amount, used in cooking mode, on the recipe screen and (with a supermarket category) in the shopping list.

- 48px row: a `size-touch` check button holding a 26px circle, the name in `body-l`, the amount in a `sage-soft` pill (`label`, `radius-full`).
- Unchecked: 2px `control-border` ring. Checked: `sage` fill with an `on-sage` check; the name turns `ink-muted` with a line-through and the pill turns `surface-sunken`.
- An optional status line under the note, `caption` in `ink-muted` after a small sync icon: the shopping list marks a
  check-off or an item made offline and not sent yet with "wird synchronisiert". For an item the server refused, it
  gives the reason after an error icon.
- Selection (to choose the ingredients of a recipe to buy): a 22px rounded square (`radius-s`) replaces the circle,
  2px `control-border` ring, `sage` fill with an `on-sage` check while selected. On the shopping list, a long press edits the row and lights it up in `sage-soft`.
- Amounts are already scaled to the servings chosen before cooking. The row never offers to change them.
- The check button carries `aria-pressed` and a label like "Karotten abhaken". In the Flutter app the whole row is one
  checkbox (`aria-checked` on the web): Flutter has no pressed state, and a checkbox is what ticking off is.
