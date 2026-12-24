import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/services/ingredient_line.dart';
import 'package:yumdoor/domain/services/text_match.dart';

const _units = [
  Unit(id: 1, name: 'g'),
  Unit(id: 2, name: 'EL'),
  Unit(id: 3, name: 'Dose', pluralName: 'Dosen'),
  Unit(id: 4, name: 'ml'),
  Unit(id: 5, name: 'kg'),
  Unit(id: 6, name: 'Prise', pluralName: 'Prisen'),
];

typedef _Parts = (double amount, String? unit, String? food, String note);

void main() {
  /// [line] with a space that has [foods]; as the server, only foods that
  /// contain the query are offered.
  _Parts parse(String line, {List<Food> foods = const []}) {
    final parsed = IngredientLine.parse(line, _units);
    final query = parsed.foodQuery;
    final draft = parsed.toDraft([
      for (final food in foods)
        if (query != null && foldText(food.name).contains(foldText(query)))
          food,
    ]);
    String? shown(({int? id, String name})? ref) =>
        ref == null ? null : '${ref.name}${ref.id == null ? ' (new)' : ''}';
    return (
      double.parse(draft.amount.toStringAsFixed(4)),
      shown(switch (draft.unit) {
        final u? => (id: u.id, name: u.name),
        null => null,
      }),
      shown(switch (draft.food) {
        final f? => (id: f.id, name: f.name),
        null => null,
      }),
      draft.note,
    );
  }

  void cases(Map<String, _Parts> lines, {List<Food> foods = const []}) {
    for (final MapEntry(key: line, value: parts) in lines.entries) {
      test('"$line"', () => expect(parse(line, foods: foods), parts));
    }
  }

  group('amount, unit, food and note', () {
    cases({
      '400g geschälte und gegarte Maronen': (
        400,
        'g',
        'Maronen (new)',
        'geschälte und gegarte',
      ),
      '200 g Mehl': (200, 'g', 'Mehl (new)', ''),
      '1 1/2 EL Olivenöl': (1.5, 'EL', 'Olivenöl (new)', ''),
      '½ TL Salz': (0.5, 'TL (new)', 'Salz (new)', ''),
      '1⁄2 TL Salz': (0.5, 'TL (new)', 'Salz (new)', ''),
      '3 Eier (Größe M)': (3, null, 'Eier (new)', 'Größe M'),
      '1 Zwiebel, fein gehackt': (1, null, 'Zwiebel (new)', 'fein gehackt'),
      '1 große rote Zwiebel(n), gewürfelt': (
        1,
        null,
        'Zwiebel (new)',
        'große rote, gewürfelt',
      ),
      '2 Dose/n Tomaten': (2, 'Dose', 'Tomaten (new)', ''),
      '1 Dose (400 g) Kichererbsen': (1, 'Dose', 'Kichererbsen (new)', '400 g'),
      '2 x 400 g Tomaten': (800, 'g', 'Tomaten (new)', '2 × 400 g'),
      '2-3 EL Öl': (2, 'EL', 'Öl (new)', '2–3'),
      '2 bis 3 Karotten': (2, null, 'Karotten (new)', '2–3'),
      'ca. 200 g Reis': (200, 'g', 'Reis (new)', 'ca.'),
      '1.000 g Mehl': (1000, 'g', 'Mehl (new)', ''),
      '1.250 kg Kartoffeln': (1.25, 'kg', 'Kartoffeln (new)', ''),
      '2 gehäufte EL Zucker': (2, 'EL', 'Zucker (new)', 'gehäufte'),
      '3 EL, gehäuft Mehl': (3, 'EL', 'Mehl (new)', 'gehäuft'),
      '3 Esslöffel Essig': (3, 'EL', 'Essig (new)', ''),
      'eine Prise Salz': (1, 'Prise', 'Salz (new)', ''),
      'etwas Salz und Pfeffer': (0, null, 'Salz und Pfeffer (new)', 'etwas'),
      'n. B. Salz': (0, null, 'Salz (new)', 'n. B.'),
      'Öl zum Braten': (0, null, 'Öl (new)', 'zum Braten'),
      '3 Zehen': (3, null, 'Zehen (new)', ''),
      '3,5 % Milch': (0, null, 'Milch (new)', '3,5 %'),
      '100 ml Milch, 3,5% Fett': (100, 'ml', 'Milch (new)', '3,5% Fett'),
      'Frisch gemahlener Pfeffer': (
        0,
        null,
        'Pfeffer (new)',
        'Frisch gemahlener',
      ),
      '200 g reife, rote Tomaten': (200, 'g', 'Tomaten (new)', 'reife, rote'),
      '100 g Gewürzgurken, fein gehackt': (
        100,
        'g',
        'Gewürzgurken (new)',
        'fein gehackt',
      ),
      '100 g frische oder TK Erbsen': (
        100,
        'g',
        'Erbsen (new)',
        'frische oder TK',
      ),
      '200 g saure Sahne': (200, 'g', 'saure Sahne (new)', ''),
      '2 cups finely chopped onions': (
        2,
        'cups (new)',
        'onions (new)',
        'finely chopped',
      ),
      '2 cloves of garlic, minced': (
        2,
        'cloves (new)',
        'garlic (new)',
        'minced',
      ),
      '100 g butter, Kerrygold': (100, 'g', 'butter (new)', 'Kerrygold'),
      '0.33333334326744 cup sugar': (0.3333, 'cup (new)', 'sugar (new)', ''),
      '1.3333334 kg Mehl': (1.3333, 'kg', 'Mehl (new)', ''),
      "1 cup mayonnaise such as Hellmann's": (
        1,
        'cup (new)',
        'mayonnaise (new)',
        "such as Hellmann's",
      ),
      '1 EL olive oil from Italy': (1, 'EL', 'olive oil (new)', 'from Italy'),
      '100 g butter zum Braten': (100, 'g', 'butter (new)', 'zum Braten'),
      '1 cup butter ((softened))': (1, 'cup (new)', 'butter (new)', 'softened'),
      '1 cup butter (softened (room temp))': (
        1,
        'cup (new)',
        'butter (new)',
        'room temp, softened',
      ),
      '1,500 grams flour': (1500, 'g', 'flour (new)', ''),
      '1 (14 oz) can tomatoes': (1, 'Dose', 'tomatoes (new)', '14 oz'),
      '200g/7oz butter': (200, 'g', 'butter (new)', '7oz'),
      '7 oz / 200 g butter': (7, 'oz (new)', 'butter (new)', '200 g'),
      '2 xl eggs': (2, null, 'xl eggs (new)', ''),
      '2x Zwiebeln': (2, null, 'Zwiebeln (new)', ''),
      '1 Zwiebel gewürfelt': (1, null, 'Zwiebel (new)', 'gewürfelt'),
      '1 Zwiebel fein gehackt': (1, null, 'Zwiebel (new)', 'fein gehackt'),
      '500 g Mehl gesiebt': (500, 'g', 'Mehl (new)', 'gesiebt'),
      '3 Eier Größe M': (3, null, 'Eier (new)', 'Größe M'),
      '1 onion chopped': (1, null, 'onion (new)', 'chopped'),
      'salt and black pepper': (0, null, 'salt and black pepper (new)', ''),
    });
  });

  group('foods the space has', () {
    cases(
      {
        '400g geschälte und gegarte Maronen': (
          400,
          'g',
          'Marone',
          'geschälte und gegarte',
        ),
        '2 Zwiebeln': (2, null, 'Zwiebel', ''),
        '4 äpfel': (4, null, 'Apfel', ''),
        '2 große Eier': (2, null, 'Ei', 'große'),
        '3 rote Zwiebeln': (3, null, 'rote Zwiebel', ''),
        '100 g Thunfisch in Öl': (100, 'g', 'Thunfisch in Öl', ''),
        '100 g Thunfisch in Wasser': (100, 'g', 'Thunfisch (new)', 'in Wasser'),
        'Salz und Pfeffer': (0, null, 'Salz und Pfeffer (new)', ''),
        'Salz und schwarzer Pfeffer': (
          0,
          null,
          'Salz und schwarzer Pfeffer (new)',
          '',
        ),
        '200 g saure Sahne': (200, 'g', 'saure Sahne (new)', ''),
        '400 ml coconut milk': (400, 'ml', 'coconut milk (new)', ''),
        '400 ml cold milk': (400, 'ml', 'cold milk (new)', ''),
        '2 large eggs': (2, null, 'eggs (new)', 'large'),
      },
      foods: const [
        Food(id: 1, name: 'Marone'),
        Food(id: 2, name: 'Zwiebel'),
        Food(id: 3, name: 'rote Zwiebel'),
        Food(id: 4, name: 'Ei', pluralName: 'Eier'),
        Food(id: 5, name: 'Reis'),
        Food(id: 6, name: 'Thunfisch in Öl'),
        Food(id: 7, name: 'Pfeffer'),
        Food(id: 8, name: 'Sahne'),
        Food(id: 9, name: 'milk'),
        Food(id: 10, name: 'Apfel'),
      ],
    );
  });

  test('a heading becomes a section header', () {
    final draft = IngredientLine.parse('Für den Teig:', _units).toDraft([]);
    expect((draft.isHeader, draft.note), (true, 'Für den Teig'));
  });

  test('too long a line is kept as note, cut to what Tandoor stores', () {
    final draft = IngredientLine.parse('Ab' * 400, _units).toDraft([]);
    expect(draft.food, isNull);
    expect(draft.note.length, 256);
    expect(draft.originalText!.length, 512);
  });

  test('keeps the line as original text', () {
    final draft = IngredientLine.parse(' 200 g Mehl ', _units).toDraft([]);
    expect(draft.originalText, '200 g Mehl');
  });
}
