import '../models/meal_type.dart';
import 'text_match.dart';

/// The usual meals of a day, in their order. The app offers each of them even
/// if the space has no meal type for it yet.
enum MealKind { breakfast, lunch, dinner, snack }

/// Names of meal types, folded ([foldText]), by what they are. Only whole
/// names: "Zweites Frühstück" is a meal type of its own.
const _names = {
  'fruhstuck': MealKind.breakfast,
  'fruehstueck': MealKind.breakfast,
  'morgenessen': MealKind.breakfast,
  'breakfast': MealKind.breakfast,
  'mittag': MealKind.lunch,
  'mittagessen': MealKind.lunch,
  'lunch': MealKind.lunch,
  'abend': MealKind.dinner,
  'abendessen': MealKind.dinner,
  'abendbrot': MealKind.dinner,
  'dinner': MealKind.dinner,
  'supper': MealKind.dinner,
  'snack': MealKind.snack,
  'snacks': MealKind.snack,
  'zwischenmahlzeit': MealKind.snack,
};

/// Which of the usual meals a meal type called [name] is, `null` if none:
/// "Abend", "abendessen" and "Dinner" are all the same.
MealKind? mealKindOf(String name) => _names[foldText(name.trim())];

/// Sorts meal types: the usual meals in the order of [MealKind], then the
/// others; among the same by [MealType.order], then by name (ignoring case),
/// then by id.
int compareMealTypes(MealType a, MealType b) {
  int rank(MealType type) =>
      mealKindOf(type.name)?.index ?? MealKind.values.length;
  final byKind = rank(a).compareTo(rank(b));
  if (byKind != 0) return byKind;
  final byOrder = a.order.compareTo(b.order);
  if (byOrder != 0) return byOrder;
  final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
  if (byName != 0) return byName;
  return a.id.compareTo(b.id);
}

/// The meal types to choose from: those of the space, [types], and one for
/// each usual meal they lack, called as [nameOf] says. Those aren't on the
/// server yet ([isUnsavedMealType]); it gets one once it is used.
List<MealType> mealTypeOptions(
  List<MealType> types, {
  required String Function(MealKind kind) nameOf,
}) {
  final kinds = {for (final type in types) mealKindOf(type.name)};
  final names = {for (final type in types) foldText(type.name.trim())};
  return [
    ...types,
    for (final kind in MealKind.values)
      if (nameOf(kind) case final name
          when !kinds.contains(kind) && !names.contains(foldText(name)))
        MealType(id: -1 - kind.index, name: name),
  ]..sort(compareMealTypes);
}

/// The one of [options] ([mealTypeOptions]) to start with: the one called
/// [lastName], used last time, else one of the same kind, else dinner.
///
/// A dinner the space lacks is only suggested if no other type of the space
/// could be its dinner under a name unknown here ("Dîner"): using it adds it
/// for everyone.
MealType? suggestedMealType(List<MealType> options, String? lastName) {
  final name = lastName?.toLowerCase();
  // Under another name on another server, or gone.
  final kind = mealKindOf(lastName ?? '') ?? MealKind.dinner;
  final suggested =
      options.where((type) => type.name.toLowerCase() == name).firstOrNull ??
      options.where((type) => mealKindOf(type.name) == kind).firstOrNull;
  if (suggested != null && !isUnsavedMealType(suggested)) return suggested;
  return options
          .where(
            (type) => !isUnsavedMealType(type) && mealKindOf(type.name) == null,
          )
          .firstOrNull ??
      suggested ??
      options.firstOrNull;
}

/// Whether [type] is one of [mealTypeOptions] that the server doesn't have.
bool isUnsavedMealType(MealType type) => type.id < 0;
