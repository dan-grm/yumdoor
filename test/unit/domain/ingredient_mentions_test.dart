import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/ingredient.dart';
import 'package:yumdoor/domain/services/ingredient_mentions.dart';

void main() {
  /// The words of [text] found for foods called [names].
  List<String> found(List<String> names, String text) => [
    for (final mention in IngredientMentions([
      for (final (i, name) in names.indexed)
        Ingredient(
          id: i,
          food: Food(id: i, name: name),
        ),
    ]).find(text))
      text.substring(mention.start, mention.end),
  ];

  void check(Iterable<(String name, String text, List<String> words)> cases) {
    for (final (name, text, words) in cases) {
      expect(found([name], text), words, reason: '"$name" in "$text"');
    }
  }

  test('finds ingredients, ignoring case', () {
    expect(found(['Mehl', 'Butter'], 'Das Mehl mit der Butter zu Teig'), [
      'Mehl',
      'Butter',
    ]);
    check([
      ('mehl', 'MEHL sieben.', ['MEHL']),
      ('Feta', 'Feta, Honig', ['Feta']),
      ('Crème fraîche', 'Creme fraiche unterrühren', ['Creme fraiche']),
    ]);
  });

  test('finds plural and inflected forms, both ways', () {
    check([
      ('Apfel', 'Die Äpfel schälen, zwischen den Äpfeln', ['Äpfel', 'Äpfeln']),
      ('Äpfel', 'Den Apfel schälen', ['Apfel']),
      ('Karotte', 'karotten raspeln', ['karotten']),
      ('Zwiebeln', 'eine Zwiebel würfeln', ['Zwiebel']),
      ('Ei', 'Eier und Eiern', ['Eier', 'Eiern']),
      ('Eier', 'Das Ei trennen', ['Ei']),
      ('Kartoffel', 'die Kartoffeln', ['Kartoffeln']),
      ('Nuss', 'Nüsse hacken', ['Nüsse']),
      ('Onion', 'Slice the onions', ['onions']),
      ('tomato', 'Add tomatoes', ['tomatoes']),
      ('Berry', 'the berries', ['berries']),
    ]);
  });

  test('uses the plural name of the food', () {
    final mentions = IngredientMentions(const [
      Ingredient(
        id: 1,
        food: Food(id: 1, name: 'leaf', pluralName: 'leaves'),
      ),
    ]);
    expect(mentions.find('Tear the leaves.'), hasLength(1));
  });

  test('finds names that differ from the text', () {
    check([
      ('brauner Zucker', 'den braunen Zucker', ['braunen Zucker']),
      ('Rote Zwiebel', 'Die roten Zwiebeln', ['roten Zwiebeln']),
      ('Rote Zwiebel', 'Die Zwiebel würfeln', ['Zwiebel']),
      ('Kreuzkümmel, gemahlen', 'mit Kreuzkümmel', ['Kreuzkümmel']),
      ('Tomaten (Dose)', 'Tomaten zugeben', ['Tomaten']),
      ('Parmesan gerieben', 'Parmesan darüber', ['Parmesan']),
      ('Olivenöl', 'mit Öl mischen', ['Öl']),
      ('Frühlingszwiebeln', 'die Zwiebeln', ['Zwiebeln']),
      ('Salz und Pfeffer', 'mit Salz und Pfeffer', ['Salz und Pfeffer']),
    ]);
  });

  test('takes no numbers or descriptions for the ingredient', () {
    check([
      ('Milch 3,5%', '3 Eier mit der Milch', ['Milch']),
      ('Sahne 30% Fett', 'auf 30 cm, mit Sahne und Fett', ['Sahne']),
      ('Mehl Type 550', '550 g Mehl', ['Mehl']),
      ('Paprika rot', 'Paprika braten, bis sie rot ist', ['Paprika']),
      ('00', '00 Mehl', []),
    ]);
  });

  test('finds no parts of words', () {
    check([
      ('Mehl', 'Mehlschwitze rühren', []),
      ('Ei', 'Eis, Eisen und Teig', []),
      ('Reis', 'Eis', []),
      ('Karotte', 'Die Karotten-Ingwer-Suppe', []),
      ('Kirsche', 'Kirsch- und Apfelsaft', []),
      ('Butter', 'Butterbrot', []),
    ]);
  });

  test('is not fooled by similar words', () {
    check([
      ('Salz', 'Salzen und mit Pfeffer', []),
      ('Pfeffer', 'alles pfeffern', []),
      ('Butter', 'die Form buttern', []),
      ('Öl', 'das Blech ölen', []),
      ('Topfen', 'in zwei Töpfen', []),
      ('Mus', 'es muss kochen', []),
      ('Tomaten in Stücken', 'in Stücke schneiden', []),
      ('Tomatenstücke', 'in Stücke schneiden', []),
      ('Parmesan gerieben', 'die geriebene Schale', []),
      ('brauner Zucker', 'brauner. Zucker', ['Zucker']),
      ('Zucker', 'nichts davon', []),
    ]);
  });

  test('takes the longest name', () {
    final names = ['Zucker', 'brauner Zucker'];
    const text = 'braunen Zucker und Zucker';
    final mentions = IngredientMentions([
      for (final (i, name) in names.indexed)
        Ingredient(
          id: i,
          food: Food(id: i, name: name),
        ),
    ]).find(text);
    expect(
      [for (final m in mentions) m.ingredients.map((i) => i.id)],
      [
        [1],
        [0],
      ],
    );
  });

  test('says nothing if several could be meant', () {
    expect(
      found(['rote Zwiebel', 'weiße Zwiebel'], 'Die Zwiebeln würfeln'),
      isEmpty,
    );
    expect(found(['Olivenöl', 'Rapsöl'], 'Öl erhitzen'), isEmpty);
    expect(found(['rote Zwiebel', 'weiße Zwiebel'], 'weiße Zwiebel'), [
      'weiße Zwiebel',
    ]);
  });

  test('lists every line with the same food', () {
    const butter = Food(id: 1, name: 'Butter');
    final mention = IngredientMentions(const [
      Ingredient(id: 1, food: butter, amount: 50),
      Ingredient(id: 2, isHeader: true, note: 'Butter'),
      Ingredient(id: 3, food: butter, amount: 20, note: 'weich'),
      Ingredient(id: 4, note: 'Butter'),
    ]).find('Butter schmelzen').single;
    expect(mention.ingredients.map((i) => i.id), [1, 3]);
  });

  test('works without ingredients or text', () {
    expect(IngredientMentions(const []).find('Mehl'), isEmpty);
    expect(found(['Mehl'], ''), isEmpty);
    expect(found(['()', ','], 'Mehl () ,'), isEmpty);
  });
}
