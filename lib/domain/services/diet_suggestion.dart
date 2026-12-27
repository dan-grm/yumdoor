import '../models/diet.dart';
import '../models/food.dart';
import 'text_match.dart';

/// Plant-based things named after animal ones, before anything else.
final _plantBased = RegExp(
  r'\bvegan|\bplant.?based|pflanzlich|tofu|\bseitan|\btempeh|'
  // Kokosmilch, Hafer-Drink, soy yogurt, oat cream
  r'(kokos(nuss)?|soja|hafer|mandel|reis|cashew|haselnuss|erbsen|coconut|'
  r'soya?|oat|almond|rice|cashew)[\s-]*'
  r'(milch|drink|joghurt|jogurt|sahne|cuisine|cream|creme|milk|yogh?urt)|'
  r'milchreis|'
  r'(erdnuss|mandel|cashew|nuss|kakao|shea|apfel|peanut|almond|cashew|nut|'
  r'cocoa|apple)[\s-]*(butter|mus)|butternu(t|ss)|butter ?bean|butterbohne|'
  r'fleischtomate|beef ?steak tomato|austernpilz|austernseitling|'
  r'oyster mushroom|eisberg|eggplant|cream of tartar|creamed coconut',
);

/// Parts of names of things from dead animals. Long enough not to be in
/// other words.
const _animalParts = [
  'fleisch', 'hahnchen', 'huhn', 'hendl', 'geflugel', 'poulet', 'truthahn', //
  'schwein',
  'rinder',
  'rindfl',
  'rindsg',
  'rindsb',
  'speck',
  'schinken',
  'wurst', //
  'wurstchen', 'salami', 'chorizo', 'pancetta', 'prosciutto', 'guanciale', //
  'mortadella', 'nduja', 'merguez', 'cabanossi', 'frikadelle', 'schnitzel', //
  'gulasch', 'roulade', 'kassler', 'steak', 'bacon', 'gelatin', 'schmalz', //
  'fisch', 'lachs', 'forelle', 'kabeljau', 'dorsch', 'seelachs', 'hering', //
  'makrele', 'sardine', 'sardelle', 'anchov', 'garnele', 'shrimp', //
  'krabbe', 'scampi', 'hummer', 'tintenfisch', 'calamar', 'miesmuschel', //
  'jakobsmuschel', 'venusmuschel', 'kaviar', 'surimi', 'worcester', //
  'chicken', 'turkey', 'pork', 'meat', 'sausage', 'salmon', 'tuna', //
  'fish', 'prawn', 'lobster', 'mussel', 'oyster', 'squid', 'octopus', //
  'pepperoni',
  'mackerel',
  'herring',
  'lammfl',
  'lammke',
  'lammha',
  'lammko',
  'kaninchen',
  'wildschwein', //
];

/// The same, but only as whole words, as they are in others ("Rinde",
/// "Schaltier").
const _animalWords = {
  'rind', 'lamm', 'pute', 'puten', 'putenbrust', 'putenschnitzel', 'ente', //
  'entenbrust', 'entenkeule', 'gans', 'kalb', 'kalbsfond', 'reh', 'hirsch', //
  'leber', 'mett', 'filet', 'hack', 'aal', 'muscheln', 'beef', 'veal', //
  'lamb', 'duck', 'goose', 'ham', 'cod', 'trout', 'clams', 'lard', 'crab', //
  'liver', 'venison', 'mince', 'anchovies', 'fond', 'hahn',
};

/// Parts of names of animal products that are vegetarian.
const _vegetarianParts = [
  'milch', 'butter', 'joghurt', 'jogurt', 'quark', 'sahne', 'schmand', //
  'kase', 'mozzarella', 'mascarpone', 'ricotta', 'halloumi', 'camembert', //
  'gouda', 'emmentaler', 'cheddar', 'feta', 'eigelb', 'eiweiss', 'eischnee', //
  'eiernudel', 'honig', 'creme fraiche', 'mayonnaise', 'molke', 'burrata', //
  'cheese', 'cream', 'milk', 'yogurt', 'yoghurt', 'honey', 'paneer', //
];

/// The same, but only as whole words.
const _vegetarianWords = {
  'ei', 'eier', 'huhnerei', 'huhnereier', 'rahm', 'skyr', 'kefir', 'ghee', //
  'egg', 'eggs', 'whey', 'mayo', 'curd',
};

/// Parts of names of plants and other vegan basics.
const _veganParts = [
  // Vegetables
  'tomate', 'karotte', 'mohre', 'zwiebel', 'knoblauch', 'kartoffel', //
  'paprika', 'gurke', 'zucchini', 'aubergine', 'brokkoli', 'blumenkohl', //
  'kohl', 'spinat', 'mangold', 'sellerie', 'lauch', 'porree', 'pastinake', //
  'kurbis', 'radieschen', 'rettich', 'rote bete', 'spargel', 'fenchel', //
  'artischocke', 'champignon', 'pilz', 'pfifferling', 'salat', 'rucola', //
  'avocado', 'olive', 'kapern', 'chili', 'chilli', 'jalapeno', 'schalotte', //
  'gemuse', 'zuckerschote', 'wirsing', 'chicoree', 'steckrube', 'topinambur', //
  'tomato', 'carrot', 'onion', 'garlic', 'potato', 'cucumber', 'broccoli', //
  'cauliflower', 'cabbage', 'spinach', 'celery', 'pumpkin', 'squash', //
  'mushroom', 'lettuce', 'asparagus', 'fennel', 'shallot', 'courgette', //
  'aubergine', 'eggplant', 'bell pepper', 'capers', 'scallion', 'radish', //
  // Pulses, grains, nuts and seeds
  'bohne', 'erbse', 'linse', 'kichererbse', 'reis', 'quinoa', 'couscous', //
  'bulgur', 'hirse', 'polenta', 'haferflocken', 'mehl', 'griess', 'starke', //
  'spaghetti', 'penne', 'mandel', 'walnuss', 'haselnuss', 'cashew', //
  'erdnuss', 'nusse', 'pinienkern', 'sesam', 'leinsamen', 'chiasamen', //
  'kurbiskern', 'sonnenblumenkern', 'lentil', 'chickpea', 'beans', 'flour', //
  'oats', 'starch', 'almond', 'walnut', 'hazelnut', 'peanut', 'sesame', //
  // Fruit
  'apfel', 'birne', 'banane', 'orange', 'zitrone', 'limette', 'erdbeer', //
  'himbeer', 'heidelbeer', 'blaubeer', 'brombeer', 'kirsche', 'pfirsich', //
  'aprikose', 'pflaume', 'zwetschge', 'traube', 'mango', 'ananas', //
  'granatapfel', 'rosine', 'dattel', 'feige', 'rhabarber', 'melone', //
  'apple', 'banana', 'lemon', 'lime', 'berry', 'berries', 'cherry', //
  'peach', 'raisin', 'pineapple', 'kokos', 'coconut',
  // Herbs, spices and basics
  'basilikum', 'petersilie', 'schnittlauch', 'koriander', 'minze', 'dill', //
  'thymian', 'rosmarin', 'oregano', 'majoran', 'salbei', 'lorbeer', //
  'ingwer', 'kurkuma', 'kreuzkummel', 'kummel', 'zimt', 'muskat', 'vanill', //
  'kardamom', 'pfeffer', 'salz', 'zucker', 'essig', 'hefe', 'backpulver', //
  'natron', 'senf', 'sojasauce', 'sojasosse', 'gemusebruhe', 'gemusefond', //
  'ahornsirup', 'agavendicksaft', 'currypulver', 'olivenol', 'rapsol', //
  'sonnenblumenol', 'basil', 'parsley', 'coriander', 'cilantro', 'thyme', //
  'rosemary', 'sage', 'ginger', 'turmeric', 'cumin', 'cinnamon', 'nutmeg', //
  'pepper', 'sugar', 'vinegar', 'yeast', 'baking powder', 'baking soda', //
  'mustard', 'soy sauce', 'maple syrup', 'vegetable stock', //
  'vegetable broth', 'olive oil',
];

/// The same, but only as whole words.
const _veganWords = {
  'wasser', 'ol', 'mais', 'minze', 'kresse', 'natron', 'nelken', 'curry', //
  'water', 'salt', 'oil', 'corn', 'rice', 'mint', 'peas', 'leek', 'kale', //
  'beet', 'chives', 'bay', 'cloves', 'obst', 'soja', 'soy',
};

final _separators = RegExp('[^a-z0-9]+');

/// What [food] likely is, going by its name in German or English; `null` if
/// the name doesn't say. Only a suggestion: it counts once someone confirms
/// it.
///
/// A name with parts of several kinds ("Käsewurst") gets the strictest, and
/// one that often but not always is ("Pesto", "Schokolade", "Parmesan") gets
/// none.
Diet? suggestDiet(Food food) =>
    _suggest(food.name) ??
    switch (food.pluralName) {
      final plural? => _suggest(plural),
      null => null,
    };

Diet? _suggest(String text) {
  final name = foldText(text);
  if (_plantBased.hasMatch(name)) return Diet.vegan;
  if (name.contains('vegetarisch') || name.contains('vegetarian')) {
    return Diet.vegetarian;
  }
  final words = name.split(_separators).toSet();
  bool has(List<String> parts, Set<String> whole) =>
      parts.any(name.contains) || words.any(whole.contains);
  // Hens' eggs are named after the hen.
  if (words.contains('huhnerei') || words.contains('huhnereier')) {
    return Diet.vegetarian;
  }
  if (has(_animalParts, _animalWords)) return Diet.neither;
  if (has(_vegetarianParts, _vegetarianWords)) return Diet.vegetarian;
  if (has(_veganParts, _veganWords)) return Diet.vegan;
  return null;
}
