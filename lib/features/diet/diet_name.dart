import '../../domain/models/diet.dart';
import '../../l10n/l10n.dart';

/// What [diet] is called in the app.
String dietName(AppLocalizations l10n, Diet diet) => switch (diet) {
  Diet.vegan => l10n.dietVegan,
  Diet.vegetarian => l10n.dietVegetarian,
  Diet.neither => l10n.dietNeither,
};
