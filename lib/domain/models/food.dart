import 'package:freezed_annotation/freezed_annotation.dart';

import 'diet.dart';
import 'shopping.dart';

part 'food.freezed.dart';
part 'food.g.dart';

/// A food such as "Karotte". Foods form a tree ("Gemüse > Wurzelgemüse >
/// Karotte"); filtering by a food includes its children.
@freezed
abstract class Food with _$Food {
  const factory Food({
    required int id,
    required String name,
    String? pluralName,

    /// The parent in the food tree, `null` for a root.
    int? parentId,

    /// Someone in the household has it at home.
    @Default(false) bool onHand,

    /// Never goes on the shopping list (salt, water).
    @Default(false) bool ignoreShopping,

    /// The food's description in Tandoor; empty if it has none.
    @Default('') String description,

    /// Where it is in the supermarket; `null` for a food without one.
    SupermarketCategory? category,

    /// Whether it is vegan or vegetarian; `null` if nobody classified it.
    Diet? diet,
  }) = _Food;

  factory Food.fromJson(Map<String, dynamic> json) => _$FoodFromJson(json);
}
