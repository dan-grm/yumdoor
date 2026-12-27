import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../domain/models/food.dart';
import '../../domain/models/unit.dart';
import 'diet_mapper.dart';
import 'mapping.dart';
import 'shopping_mapper.dart';

extension FoodMapper on api.Food {
  Food toDomain() => Food(
    id: requireId(id, 'Food'),
    name: name,
    pluralName: optionalText(pluralName),
    parentId: parent,
    onHand: foodOnhand ?? false,
    ignoreShopping: ignoreShopping ?? false,
    description: description ?? '',
    category: supermarketCategory?.toDomain(),
    diet: dietOf(properties),
  );
}

extension UnitMapper on api.Unit {
  Unit toDomain() => Unit(
    id: requireId(id, 'Unit'),
    name: name,
    pluralName: optionalText(pluralName),
  );
}
