import 'package:built_collection/built_collection.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../domain/models/diet.dart';

/// What marks the property type that holds the classification of foods: it
/// is in the type's description, so it is found even when renamed
/// (docs/TANDOOR_API.md#vegan-and-vegetarian-foods).
const dietPropertyMarker = '[yumdoor:diet]';

/// The name of the property type when it is created. The same in every
/// language, so two devices can't create two: Tandoor gets or creates types
/// by name.
const dietPropertyName = 'Vegan/Vegetarisch (Yumdoor)';

const dietPropertyDescription =
    '1 = vegan, 2 = vegetarisch/vegetarian, 3 = nein/neither. '
    '$dietPropertyMarker';

bool isDietProperty(api.PropertyType type) =>
    type.description?.contains(dietPropertyMarker) ?? false;

extension DietAmount on Diet {
  /// The `property_amount` that stands for this.
  double get amount => switch (this) {
    Diet.vegan => 1,
    Diet.vegetarian => 2,
    Diet.neither => 3,
  };
}

/// The classification in the [properties] of a food; `null` if there is none
/// or its value means nothing to Yumdoor.
Diet? dietOf(BuiltList<api.Property>? properties) {
  for (final property in properties ?? const <api.Property>[]) {
    if (!isDietProperty(property.propertyType)) continue;
    return Diet.values
        .where((diet) => diet.amount == property.propertyAmount)
        .firstOrNull;
  }
  return null;
}
