import 'dart:convert';

/// What can be in season: a keyword or a food (ingredient) of the space.
enum SeasonItemKind { keyword, food }

/// A keyword or food that is in season, as it exists in the space.
class SeasonItem {
  const SeasonItem({
    required this.kind,
    required this.id,
    required this.name,
    this.defaultKey,
  });

  final SeasonItemKind kind;
  final int id;
  final String name;

  /// The key of the default it comes from (`SeasonDefault.key`), `null` if
  /// the user added it.
  final String? defaultKey;

  @override
  bool operator ==(Object other) =>
      other is SeasonItem &&
      other.kind == kind &&
      other.id == id &&
      other.name == name &&
      other.defaultKey == defaultKey;

  @override
  int get hashCode => Object.hash(kind, id, name, defaultKey);

  @override
  String toString() => 'SeasonItem(${kind.name} $id $name)';
}

/// What the user changed about one month's defaults: what they added, and
/// which defaults they removed. The defaults themselves aren't stored, so
/// ones that match nothing in the space yet show once it exists.
class SeasonChanges {
  const SeasonChanges({
    this.keywords = const {},
    this.foods = const {},
    this.removedKeywords = const {},
    this.removedFoods = const {},
  });

  /// Added keywords and foods: id → name when it was added, empty if not
  /// known.
  final Map<int, String> keywords;
  final Map<int, String> foods;

  /// The keys of removed defaults (`SeasonDefault.key`).
  final Set<String> removedKeywords;
  final Set<String> removedFoods;

  static const none = SeasonChanges();

  Map<int, String> added(SeasonItemKind kind) => switch (kind) {
    SeasonItemKind.keyword => keywords,
    SeasonItemKind.food => foods,
  };

  Set<String> removed(SeasonItemKind kind) => switch (kind) {
    SeasonItemKind.keyword => removedKeywords,
    SeasonItemKind.food => removedFoods,
  };

  bool get isEmpty =>
      keywords.isEmpty &&
      foods.isEmpty &&
      removedKeywords.isEmpty &&
      removedFoods.isEmpty;

  SeasonChanges _with(
    SeasonItemKind kind, {
    Map<int, String>? added,
    Set<String>? removed,
  }) => switch (kind) {
    SeasonItemKind.keyword => SeasonChanges(
      keywords: added ?? keywords,
      foods: foods,
      removedKeywords: removed ?? removedKeywords,
      removedFoods: removedFoods,
    ),
    SeasonItemKind.food => SeasonChanges(
      keywords: keywords,
      foods: added ?? foods,
      removedKeywords: removedKeywords,
      removedFoods: removed ?? removedFoods,
    ),
  };

  Map<String, Object> _toJson() {
    Map<String, String> names(Map<int, String> added) => {
      for (final id in added.keys.toList()..sort()) '$id': added[id]!,
    };
    return {
      if (keywords.isNotEmpty) 'keywords': names(keywords),
      if (foods.isNotEmpty) 'foods': names(foods),
      if (removedKeywords.isNotEmpty)
        'removed_keywords': removedKeywords.toList()..sort(),
      if (removedFoods.isNotEmpty)
        'removed_foods': removedFoods.toList()..sort(),
    };
  }

  static SeasonChanges _fromJson(Map<String, Object?> json) {
    Map<int, String> names(Object? value) => {
      if (value is Map<String, Object?>)
        for (final MapEntry(:key, :value) in value.entries)
          ?int.tryParse(key): value is String ? value : '',
    };
    Set<String> keys(Object? value) => {
      if (value is List<Object?>) ...value.whereType<String>(),
    };
    return SeasonChanges(
      keywords: names(json['keywords']),
      foods: names(json['foods']),
      removedKeywords: keys(json['removed_keywords']),
      removedFoods: keys(json['removed_foods']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SeasonChanges &&
      jsonEncode(other._toJson()) == jsonEncode(_toJson());

  @override
  int get hashCode => jsonEncode(_toJson()).hashCode;
}

/// The current user's seasons: per month (1 to 12) what they changed about
/// the defaults. Immutable.
class SeasonSettings {
  const SeasonSettings([this._months = const {}]);

  final Map<int, SeasonChanges> _months;

  /// Whether every month is as by default.
  bool get isEmpty => _months.isEmpty;

  SeasonChanges month(int month) => _months[month] ?? SeasonChanges.none;

  SeasonSettings _withMonth(int month, SeasonChanges changes) =>
      SeasonSettings({
        for (final MapEntry(:key, :value) in _months.entries)
          if (key != month) key: value,
        if (!changes.isEmpty) month: changes,
      });

  /// Adds the keyword or food [id], called [name], to [month].
  SeasonSettings add(
    int month,
    SeasonItemKind kind,
    int id, {
    required String name,
  }) {
    final changes = this.month(month);
    return _withMonth(
      month,
      changes._with(kind, added: {...changes.added(kind), id: name}),
    );
  }

  /// Takes [item] out of [month], for good if it is a default.
  SeasonSettings remove(int month, SeasonItem item) {
    final changes = this.month(month);
    return _withMonth(
      month,
      changes._with(
        item.kind,
        added: {
          for (final MapEntry(:key, :value) in changes.added(item.kind).entries)
            if (key != item.id) key: value,
        },
        removed: {...changes.removed(item.kind), ?item.defaultKey},
      ),
    );
  }

  /// [month] as by default.
  SeasonSettings reset(int month) => _withMonth(month, SeasonChanges.none);

  /// Adds the keywords that earlier versions kept on the device only:
  /// `{"1": [4, 7], "names": {"4": "Spargel"}}`, month → keyword ids. Unchanged
  /// if [json] isn't that.
  SeasonSettings withDeviceKeywords(String json) {
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      return this;
    }
    if (decoded is! Map<String, Object?>) return this;
    final names = decoded['names'];
    var result = this;
    for (final MapEntry(:key, :value) in decoded.entries) {
      final month = int.tryParse(key);
      if (month == null || month < 1 || month > 12 || value is! List<Object?>) {
        continue;
      }
      for (final id in value.whereType<int>()) {
        final name = names is Map<String, Object?> ? names['$id'] : null;
        result = result.add(
          month,
          SeasonItemKind.keyword,
          id,
          name: name is String ? name : '',
        );
      }
    }
    return result;
  }

  Map<String, Object> toJson() => {
    for (final month in _months.keys.toList()..sort())
      '$month': _months[month]!._toJson(),
  };

  /// Reads what [toJson] wrote, leaving out what it can't read.
  factory SeasonSettings.fromJson(Map<String, Object?> json) => SeasonSettings({
    for (final MapEntry(:key, :value) in json.entries)
      if (int.tryParse(key) case final month?
          when month >= 1 && month <= 12 && value is Map<String, Object?>)
        month: SeasonChanges._fromJson(value),
  });

  @override
  bool operator ==(Object other) =>
      other is SeasonSettings &&
      jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;

  @override
  String toString() => 'SeasonSettings(${jsonEncode(toJson())})';
}
