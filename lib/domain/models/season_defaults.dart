import 'season_settings.dart';

/// Something that is usually in season, by its German name. It only counts
/// where the space has a keyword or food called that; none is ever created.
class SeasonDefault {
  const SeasonDefault(this.singular, [this.plural]);

  final String singular;

  /// `null` if it is the same or there is none.
  final String? plural;

  /// Identifies it in the user's settings: don't change the [singular] of a
  /// default, or it comes back for those who removed it.
  String get key => singular.toLowerCase();

  /// Whether [name], in the singular or plural, means this. Ignores case.
  bool matches(String name) {
    final lower = name.trim().toLowerCase();
    return lower == key || lower == plural?.toLowerCase();
  }
}

/// The defaults of [month] (1 to 12), for Germany.
List<SeasonDefault> seasonDefaults(int month, SeasonItemKind kind) {
  final (keywords, foods) = _months[month - 1];
  return switch (kind) {
    SeasonItemKind.keyword => keywords,
    SeasonItemKind.food => foods,
  };
}

const _winter = SeasonDefault('Winter');
const _spring = SeasonDefault('Frühling');
const _easter = SeasonDefault('Ostern');
const _summer = SeasonDefault('Sommer');
const _barbecue = SeasonDefault('Grillen');
const _autumn = SeasonDefault('Herbst');
const _christmas = SeasonDefault('Weihnachten');

const _kale = SeasonDefault('Grünkohl');
const _brusselsSprouts = SeasonDefault('Rosenkohl');
const _leek = SeasonDefault('Lauch');
const _lambsLettuce = SeasonDefault('Feldsalat');
const _parsnip = SeasonDefault('Pastinake', 'Pastinaken');
const _wildGarlic = SeasonDefault('Bärlauch');
const _spinach = SeasonDefault('Spinat');
const _asparagus = SeasonDefault('Spargel');
const _rhubarb = SeasonDefault('Rhabarber');
const _radish = SeasonDefault('Radieschen');
const _strawberry = SeasonDefault('Erdbeere', 'Erdbeeren');
const _kohlrabi = SeasonDefault('Kohlrabi', 'Kohlrabis');
const _cherry = SeasonDefault('Kirsche', 'Kirschen');
const _pea = SeasonDefault('Erbse', 'Erbsen');
const _zucchini = SeasonDefault('Zucchini', 'Zucchinis');
const _tomato = SeasonDefault('Tomate', 'Tomaten');
const _cucumber = SeasonDefault('Gurke', 'Gurken');
const _raspberry = SeasonDefault('Himbeere', 'Himbeeren');
const _blueberry = SeasonDefault('Heidelbeere', 'Heidelbeeren');
const _pepper = SeasonDefault('Paprika', 'Paprikas');
const _aubergine = SeasonDefault('Aubergine', 'Auberginen');
const _corn = SeasonDefault('Mais');
const _plum = SeasonDefault('Pflaume', 'Pflaumen');
const _pumpkin = SeasonDefault('Kürbis', 'Kürbisse');
const _apple = SeasonDefault('Apfel', 'Äpfel');
const _pear = SeasonDefault('Birne', 'Birnen');
const _mushroom = SeasonDefault('Pilz', 'Pilze');
const _chestnut = SeasonDefault('Marone', 'Maronen');
const _beetroot = SeasonDefault('Rote Bete', 'Rote Beten');

/// Keywords and foods from January to December.
const List<(List<SeasonDefault>, List<SeasonDefault>)> _months = [
  ([_winter], [_kale, _brusselsSprouts, _leek, _lambsLettuce, _parsnip]),
  ([_winter], [_kale, _brusselsSprouts, _leek, _lambsLettuce]),
  ([_spring], [_wildGarlic, _leek, _spinach]),
  ([_spring, _easter], [_wildGarlic, _asparagus, _rhubarb, _spinach, _radish]),
  ([_spring], [_asparagus, _rhubarb, _strawberry, _kohlrabi, _radish]),
  ([_summer, _barbecue], [_strawberry, _asparagus, _cherry, _pea, _zucchini]),
  (
    [_summer, _barbecue],
    [_tomato, _zucchini, _cucumber, _raspberry, _blueberry, _cherry],
  ),
  ([_summer, _barbecue], [_tomato, _pepper, _aubergine, _corn, _plum]),
  ([_autumn], [_pumpkin, _plum, _apple, _pear, _mushroom]),
  ([_autumn], [_pumpkin, _apple, _pear, _chestnut, _beetroot]),
  ([_autumn], [_kale, _brusselsSprouts, _pumpkin, _leek, _lambsLettuce]),
  (
    [_winter, _christmas],
    [_kale, _brusselsSprouts, _lambsLettuce, _chestnut, _parsnip],
  ),
];
