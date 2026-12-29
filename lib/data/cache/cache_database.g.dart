// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cache_database.dart';

// ignore_for_file: type=lint
class $CachedRecipesTable extends CachedRecipes
    with TableInfo<$CachedRecipesTable, CachedRecipeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedRecipesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _imageUrlMeta = const VerificationMeta(
    'imageUrl',
  );
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
    'image_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastOpenedAtMeta = const VerificationMeta(
    'lastOpenedAt',
  );
  @override
  late final GeneratedColumn<int> lastOpenedAt = GeneratedColumn<int>(
    'last_opened_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    imageUrl,
    updatedAt,
    json,
    lastOpenedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_recipe';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedRecipeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('image_url')) {
      context.handle(
        _imageUrlMeta,
        imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('last_opened_at')) {
      context.handle(
        _lastOpenedAtMeta,
        lastOpenedAt.isAcceptableOrUnknown(
          data['last_opened_at']!,
          _lastOpenedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastOpenedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedRecipeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedRecipeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      imageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_url'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      lastOpenedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_opened_at'],
      )!,
    );
  }

  @override
  $CachedRecipesTable createAlias(String alias) {
    return $CachedRecipesTable(attachedDatabase, alias);
  }
}

class CachedRecipeRow extends DataClass implements Insertable<CachedRecipeRow> {
  final int id;
  final String name;

  /// `Recipe.image`, to find the images no recipe uses any more.
  final String? imageUrl;
  final DateTime? updatedAt;
  final String json;

  /// Milliseconds since the epoch; the least recently opened go first.
  final int lastOpenedAt;
  const CachedRecipeRow({
    required this.id,
    required this.name,
    this.imageUrl,
    this.updatedAt,
    required this.json,
    required this.lastOpenedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || imageUrl != null) {
      map['image_url'] = Variable<String>(imageUrl);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    map['json'] = Variable<String>(json);
    map['last_opened_at'] = Variable<int>(lastOpenedAt);
    return map;
  }

  CachedRecipesCompanion toCompanion(bool nullToAbsent) {
    return CachedRecipesCompanion(
      id: Value(id),
      name: Value(name),
      imageUrl: imageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(imageUrl),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      json: Value(json),
      lastOpenedAt: Value(lastOpenedAt),
    );
  }

  factory CachedRecipeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedRecipeRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      imageUrl: serializer.fromJson<String?>(json['imageUrl']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      json: serializer.fromJson<String>(json['json']),
      lastOpenedAt: serializer.fromJson<int>(json['lastOpenedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'imageUrl': serializer.toJson<String?>(imageUrl),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'json': serializer.toJson<String>(json),
      'lastOpenedAt': serializer.toJson<int>(lastOpenedAt),
    };
  }

  CachedRecipeRow copyWith({
    int? id,
    String? name,
    Value<String?> imageUrl = const Value.absent(),
    Value<DateTime?> updatedAt = const Value.absent(),
    String? json,
    int? lastOpenedAt,
  }) => CachedRecipeRow(
    id: id ?? this.id,
    name: name ?? this.name,
    imageUrl: imageUrl.present ? imageUrl.value : this.imageUrl,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    json: json ?? this.json,
    lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
  );
  CachedRecipeRow copyWithCompanion(CachedRecipesCompanion data) {
    return CachedRecipeRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      json: data.json.present ? data.json.value : this.json,
      lastOpenedAt: data.lastOpenedAt.present
          ? data.lastOpenedAt.value
          : this.lastOpenedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedRecipeRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('json: $json, ')
          ..write('lastOpenedAt: $lastOpenedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, imageUrl, updatedAt, json, lastOpenedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedRecipeRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.imageUrl == this.imageUrl &&
          other.updatedAt == this.updatedAt &&
          other.json == this.json &&
          other.lastOpenedAt == this.lastOpenedAt);
}

class CachedRecipesCompanion extends UpdateCompanion<CachedRecipeRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> imageUrl;
  final Value<DateTime?> updatedAt;
  final Value<String> json;
  final Value<int> lastOpenedAt;
  const CachedRecipesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.json = const Value.absent(),
    this.lastOpenedAt = const Value.absent(),
  });
  CachedRecipesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.imageUrl = const Value.absent(),
    this.updatedAt = const Value.absent(),
    required String json,
    required int lastOpenedAt,
  }) : name = Value(name),
       json = Value(json),
       lastOpenedAt = Value(lastOpenedAt);
  static Insertable<CachedRecipeRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? imageUrl,
    Expression<DateTime>? updatedAt,
    Expression<String>? json,
    Expression<int>? lastOpenedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (imageUrl != null) 'image_url': imageUrl,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (json != null) 'json': json,
      if (lastOpenedAt != null) 'last_opened_at': lastOpenedAt,
    });
  }

  CachedRecipesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? imageUrl,
    Value<DateTime?>? updatedAt,
    Value<String>? json,
    Value<int>? lastOpenedAt,
  }) {
    return CachedRecipesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      updatedAt: updatedAt ?? this.updatedAt,
      json: json ?? this.json,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (lastOpenedAt.present) {
      map['last_opened_at'] = Variable<int>(lastOpenedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedRecipesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('json: $json, ')
          ..write('lastOpenedAt: $lastOpenedAt')
          ..write(')'))
        .toString();
  }
}

class $CachedImagesTable extends CachedImages
    with TableInfo<$CachedImagesTable, CachedImageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedImagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<Uint8List> bytes = GeneratedColumn<Uint8List>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [url, bytes];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_image';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedImageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    } else if (isInserting) {
      context.missing(_bytesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {url};
  @override
  CachedImageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedImageRow(
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}bytes'],
      )!,
    );
  }

  @override
  $CachedImagesTable createAlias(String alias) {
    return $CachedImagesTable(attachedDatabase, alias);
  }
}

class CachedImageRow extends DataClass implements Insertable<CachedImageRow> {
  final String url;
  final Uint8List bytes;
  const CachedImageRow({required this.url, required this.bytes});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['url'] = Variable<String>(url);
    map['bytes'] = Variable<Uint8List>(bytes);
    return map;
  }

  CachedImagesCompanion toCompanion(bool nullToAbsent) {
    return CachedImagesCompanion(url: Value(url), bytes: Value(bytes));
  }

  factory CachedImageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedImageRow(
      url: serializer.fromJson<String>(json['url']),
      bytes: serializer.fromJson<Uint8List>(json['bytes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'url': serializer.toJson<String>(url),
      'bytes': serializer.toJson<Uint8List>(bytes),
    };
  }

  CachedImageRow copyWith({String? url, Uint8List? bytes}) =>
      CachedImageRow(url: url ?? this.url, bytes: bytes ?? this.bytes);
  CachedImageRow copyWithCompanion(CachedImagesCompanion data) {
    return CachedImageRow(
      url: data.url.present ? data.url.value : this.url,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedImageRow(')
          ..write('url: $url, ')
          ..write('bytes: $bytes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(url, $driftBlobEquality.hash(bytes));
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedImageRow &&
          other.url == this.url &&
          $driftBlobEquality.equals(other.bytes, this.bytes));
}

class CachedImagesCompanion extends UpdateCompanion<CachedImageRow> {
  final Value<String> url;
  final Value<Uint8List> bytes;
  final Value<int> rowid;
  const CachedImagesCompanion({
    this.url = const Value.absent(),
    this.bytes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedImagesCompanion.insert({
    required String url,
    required Uint8List bytes,
    this.rowid = const Value.absent(),
  }) : url = Value(url),
       bytes = Value(bytes);
  static Insertable<CachedImageRow> custom({
    Expression<String>? url,
    Expression<Uint8List>? bytes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (url != null) 'url': url,
      if (bytes != null) 'bytes': bytes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedImagesCompanion copyWith({
    Value<String>? url,
    Value<Uint8List>? bytes,
    Value<int>? rowid,
  }) {
    return CachedImagesCompanion(
      url: url ?? this.url,
      bytes: bytes ?? this.bytes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<Uint8List>(bytes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedImagesCompanion(')
          ..write('url: $url, ')
          ..write('bytes: $bytes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedSavedFiltersTable extends CachedSavedFilters
    with TableInfo<$CachedSavedFiltersTable, CachedSavedFilterRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedSavedFiltersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _searchMeta = const VerificationMeta('search');
  @override
  late final GeneratedColumn<String> search = GeneratedColumn<String>(
    'search',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownMeta = const VerificationMeta('own');
  @override
  late final GeneratedColumn<bool> own = GeneratedColumn<bool>(
    'own',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("own" IN (0, 1))',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, search, own, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_saved_filter';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedSavedFilterRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('search')) {
      context.handle(
        _searchMeta,
        search.isAcceptableOrUnknown(data['search']!, _searchMeta),
      );
    }
    if (data.containsKey('own')) {
      context.handle(
        _ownMeta,
        own.isAcceptableOrUnknown(data['own']!, _ownMeta),
      );
    } else if (isInserting) {
      context.missing(_ownMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedSavedFilterRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedSavedFilterRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      search: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search'],
      ),
      own: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}own'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $CachedSavedFiltersTable createAlias(String alias) {
    return $CachedSavedFiltersTable(attachedDatabase, alias);
  }
}

class CachedSavedFilterRow extends DataClass
    implements Insertable<CachedSavedFilterRow> {
  final int id;
  final String name;

  /// The search as the `search` JSON of a saved search, `null` for one the
  /// filter chips can't show (`SavedFilter.query`).
  final String? search;
  final bool own;

  /// The position in the list.
  final int position;
  const CachedSavedFilterRow({
    required this.id,
    required this.name,
    this.search,
    required this.own,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || search != null) {
      map['search'] = Variable<String>(search);
    }
    map['own'] = Variable<bool>(own);
    map['position'] = Variable<int>(position);
    return map;
  }

  CachedSavedFiltersCompanion toCompanion(bool nullToAbsent) {
    return CachedSavedFiltersCompanion(
      id: Value(id),
      name: Value(name),
      search: search == null && nullToAbsent
          ? const Value.absent()
          : Value(search),
      own: Value(own),
      position: Value(position),
    );
  }

  factory CachedSavedFilterRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedSavedFilterRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      search: serializer.fromJson<String?>(json['search']),
      own: serializer.fromJson<bool>(json['own']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'search': serializer.toJson<String?>(search),
      'own': serializer.toJson<bool>(own),
      'position': serializer.toJson<int>(position),
    };
  }

  CachedSavedFilterRow copyWith({
    int? id,
    String? name,
    Value<String?> search = const Value.absent(),
    bool? own,
    int? position,
  }) => CachedSavedFilterRow(
    id: id ?? this.id,
    name: name ?? this.name,
    search: search.present ? search.value : this.search,
    own: own ?? this.own,
    position: position ?? this.position,
  );
  CachedSavedFilterRow copyWithCompanion(CachedSavedFiltersCompanion data) {
    return CachedSavedFilterRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      search: data.search.present ? data.search.value : this.search,
      own: data.own.present ? data.own.value : this.own,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedSavedFilterRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('search: $search, ')
          ..write('own: $own, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, search, own, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedSavedFilterRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.search == this.search &&
          other.own == this.own &&
          other.position == this.position);
}

class CachedSavedFiltersCompanion
    extends UpdateCompanion<CachedSavedFilterRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> search;
  final Value<bool> own;
  final Value<int> position;
  const CachedSavedFiltersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.search = const Value.absent(),
    this.own = const Value.absent(),
    this.position = const Value.absent(),
  });
  CachedSavedFiltersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.search = const Value.absent(),
    required bool own,
    required int position,
  }) : name = Value(name),
       own = Value(own),
       position = Value(position);
  static Insertable<CachedSavedFilterRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? search,
    Expression<bool>? own,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (search != null) 'search': search,
      if (own != null) 'own': own,
      if (position != null) 'position': position,
    });
  }

  CachedSavedFiltersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? search,
    Value<bool>? own,
    Value<int>? position,
  }) {
    return CachedSavedFiltersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      search: search ?? this.search,
      own: own ?? this.own,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (search.present) {
      map['search'] = Variable<String>(search.value);
    }
    if (own.present) {
      map['own'] = Variable<bool>(own.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedSavedFiltersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('search: $search, ')
          ..write('own: $own, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class $CachedMealPlansTable extends CachedMealPlans
    with TableInfo<$CachedMealPlansTable, CachedMealPlansRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedMealPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fromDayMeta = const VerificationMeta(
    'fromDay',
  );
  @override
  late final GeneratedColumn<String> fromDay = GeneratedColumn<String>(
    'from_day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toDayMeta = const VerificationMeta('toDay');
  @override
  late final GeneratedColumn<String> toDay = GeneratedColumn<String>(
    'to_day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storedAtMeta = const VerificationMeta(
    'storedAt',
  );
  @override
  late final GeneratedColumn<int> storedAt = GeneratedColumn<int>(
    'stored_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [fromDay, toDay, json, storedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_meal_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedMealPlansRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('from_day')) {
      context.handle(
        _fromDayMeta,
        fromDay.isAcceptableOrUnknown(data['from_day']!, _fromDayMeta),
      );
    } else if (isInserting) {
      context.missing(_fromDayMeta);
    }
    if (data.containsKey('to_day')) {
      context.handle(
        _toDayMeta,
        toDay.isAcceptableOrUnknown(data['to_day']!, _toDayMeta),
      );
    } else if (isInserting) {
      context.missing(_toDayMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('stored_at')) {
      context.handle(
        _storedAtMeta,
        storedAt.isAcceptableOrUnknown(data['stored_at']!, _storedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_storedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fromDay, toDay};
  @override
  CachedMealPlansRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedMealPlansRow(
      fromDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_day'],
      )!,
      toDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_day'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      storedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stored_at'],
      )!,
    );
  }

  @override
  $CachedMealPlansTable createAlias(String alias) {
    return $CachedMealPlansTable(attachedDatabase, alias);
  }
}

class CachedMealPlansRow extends DataClass
    implements Insertable<CachedMealPlansRow> {
  /// The first and last day asked for, as `CalendarDay.toString`.
  final String fromDay;
  final String toDay;
  final String json;

  /// When they were read from the server, in milliseconds since the epoch;
  /// the oldest go first.
  final int storedAt;
  const CachedMealPlansRow({
    required this.fromDay,
    required this.toDay,
    required this.json,
    required this.storedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['from_day'] = Variable<String>(fromDay);
    map['to_day'] = Variable<String>(toDay);
    map['json'] = Variable<String>(json);
    map['stored_at'] = Variable<int>(storedAt);
    return map;
  }

  CachedMealPlansCompanion toCompanion(bool nullToAbsent) {
    return CachedMealPlansCompanion(
      fromDay: Value(fromDay),
      toDay: Value(toDay),
      json: Value(json),
      storedAt: Value(storedAt),
    );
  }

  factory CachedMealPlansRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedMealPlansRow(
      fromDay: serializer.fromJson<String>(json['fromDay']),
      toDay: serializer.fromJson<String>(json['toDay']),
      json: serializer.fromJson<String>(json['json']),
      storedAt: serializer.fromJson<int>(json['storedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fromDay': serializer.toJson<String>(fromDay),
      'toDay': serializer.toJson<String>(toDay),
      'json': serializer.toJson<String>(json),
      'storedAt': serializer.toJson<int>(storedAt),
    };
  }

  CachedMealPlansRow copyWith({
    String? fromDay,
    String? toDay,
    String? json,
    int? storedAt,
  }) => CachedMealPlansRow(
    fromDay: fromDay ?? this.fromDay,
    toDay: toDay ?? this.toDay,
    json: json ?? this.json,
    storedAt: storedAt ?? this.storedAt,
  );
  CachedMealPlansRow copyWithCompanion(CachedMealPlansCompanion data) {
    return CachedMealPlansRow(
      fromDay: data.fromDay.present ? data.fromDay.value : this.fromDay,
      toDay: data.toDay.present ? data.toDay.value : this.toDay,
      json: data.json.present ? data.json.value : this.json,
      storedAt: data.storedAt.present ? data.storedAt.value : this.storedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedMealPlansRow(')
          ..write('fromDay: $fromDay, ')
          ..write('toDay: $toDay, ')
          ..write('json: $json, ')
          ..write('storedAt: $storedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(fromDay, toDay, json, storedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedMealPlansRow &&
          other.fromDay == this.fromDay &&
          other.toDay == this.toDay &&
          other.json == this.json &&
          other.storedAt == this.storedAt);
}

class CachedMealPlansCompanion extends UpdateCompanion<CachedMealPlansRow> {
  final Value<String> fromDay;
  final Value<String> toDay;
  final Value<String> json;
  final Value<int> storedAt;
  final Value<int> rowid;
  const CachedMealPlansCompanion({
    this.fromDay = const Value.absent(),
    this.toDay = const Value.absent(),
    this.json = const Value.absent(),
    this.storedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedMealPlansCompanion.insert({
    required String fromDay,
    required String toDay,
    required String json,
    required int storedAt,
    this.rowid = const Value.absent(),
  }) : fromDay = Value(fromDay),
       toDay = Value(toDay),
       json = Value(json),
       storedAt = Value(storedAt);
  static Insertable<CachedMealPlansRow> custom({
    Expression<String>? fromDay,
    Expression<String>? toDay,
    Expression<String>? json,
    Expression<int>? storedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fromDay != null) 'from_day': fromDay,
      if (toDay != null) 'to_day': toDay,
      if (json != null) 'json': json,
      if (storedAt != null) 'stored_at': storedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedMealPlansCompanion copyWith({
    Value<String>? fromDay,
    Value<String>? toDay,
    Value<String>? json,
    Value<int>? storedAt,
    Value<int>? rowid,
  }) {
    return CachedMealPlansCompanion(
      fromDay: fromDay ?? this.fromDay,
      toDay: toDay ?? this.toDay,
      json: json ?? this.json,
      storedAt: storedAt ?? this.storedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fromDay.present) {
      map['from_day'] = Variable<String>(fromDay.value);
    }
    if (toDay.present) {
      map['to_day'] = Variable<String>(toDay.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (storedAt.present) {
      map['stored_at'] = Variable<int>(storedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedMealPlansCompanion(')
          ..write('fromDay: $fromDay, ')
          ..write('toDay: $toDay, ')
          ..write('json: $json, ')
          ..write('storedAt: $storedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedShoppingEntriesTable extends CachedShoppingEntries
    with TableInfo<$CachedShoppingEntriesTable, CachedShoppingEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedShoppingEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, position, json];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_shopping_entry';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedShoppingEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedShoppingEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedShoppingEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
    );
  }

  @override
  $CachedShoppingEntriesTable createAlias(String alias) {
    return $CachedShoppingEntriesTable(attachedDatabase, alias);
  }
}

class CachedShoppingEntryRow extends DataClass
    implements Insertable<CachedShoppingEntryRow> {
  final int id;

  /// The position in the list, as the server sent it.
  final int position;
  final String json;
  const CachedShoppingEntryRow({
    required this.id,
    required this.position,
    required this.json,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['position'] = Variable<int>(position);
    map['json'] = Variable<String>(json);
    return map;
  }

  CachedShoppingEntriesCompanion toCompanion(bool nullToAbsent) {
    return CachedShoppingEntriesCompanion(
      id: Value(id),
      position: Value(position),
      json: Value(json),
    );
  }

  factory CachedShoppingEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedShoppingEntryRow(
      id: serializer.fromJson<int>(json['id']),
      position: serializer.fromJson<int>(json['position']),
      json: serializer.fromJson<String>(json['json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'position': serializer.toJson<int>(position),
      'json': serializer.toJson<String>(json),
    };
  }

  CachedShoppingEntryRow copyWith({int? id, int? position, String? json}) =>
      CachedShoppingEntryRow(
        id: id ?? this.id,
        position: position ?? this.position,
        json: json ?? this.json,
      );
  CachedShoppingEntryRow copyWithCompanion(
    CachedShoppingEntriesCompanion data,
  ) {
    return CachedShoppingEntryRow(
      id: data.id.present ? data.id.value : this.id,
      position: data.position.present ? data.position.value : this.position,
      json: data.json.present ? data.json.value : this.json,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedShoppingEntryRow(')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('json: $json')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, position, json);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedShoppingEntryRow &&
          other.id == this.id &&
          other.position == this.position &&
          other.json == this.json);
}

class CachedShoppingEntriesCompanion
    extends UpdateCompanion<CachedShoppingEntryRow> {
  final Value<int> id;
  final Value<int> position;
  final Value<String> json;
  const CachedShoppingEntriesCompanion({
    this.id = const Value.absent(),
    this.position = const Value.absent(),
    this.json = const Value.absent(),
  });
  CachedShoppingEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int position,
    required String json,
  }) : position = Value(position),
       json = Value(json);
  static Insertable<CachedShoppingEntryRow> custom({
    Expression<int>? id,
    Expression<int>? position,
    Expression<String>? json,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (position != null) 'position': position,
      if (json != null) 'json': json,
    });
  }

  CachedShoppingEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? position,
    Value<String>? json,
  }) {
    return CachedShoppingEntriesCompanion(
      id: id ?? this.id,
      position: position ?? this.position,
      json: json ?? this.json,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedShoppingEntriesCompanion(')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('json: $json')
          ..write(')'))
        .toString();
  }
}

class $CachedBooksTable extends CachedBooks
    with TableInfo<$CachedBooksTable, CachedBookRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedBooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recipeCountMeta = const VerificationMeta(
    'recipeCount',
  );
  @override
  late final GeneratedColumn<int> recipeCount = GeneratedColumn<int>(
    'recipe_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recipeCountAtMeta = const VerificationMeta(
    'recipeCountAt',
  );
  @override
  late final GeneratedColumn<int> recipeCountAt = GeneratedColumn<int>(
    'recipe_count_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    position,
    json,
    recipeCount,
    recipeCountAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_book';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedBookRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('recipe_count')) {
      context.handle(
        _recipeCountMeta,
        recipeCount.isAcceptableOrUnknown(
          data['recipe_count']!,
          _recipeCountMeta,
        ),
      );
    }
    if (data.containsKey('recipe_count_at')) {
      context.handle(
        _recipeCountAtMeta,
        recipeCountAt.isAcceptableOrUnknown(
          data['recipe_count_at']!,
          _recipeCountAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedBookRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedBookRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      recipeCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipe_count'],
      ),
      recipeCountAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipe_count_at'],
      ),
    );
  }

  @override
  $CachedBooksTable createAlias(String alias) {
    return $CachedBooksTable(attachedDatabase, alias);
  }
}

class CachedBookRow extends DataClass implements Insertable<CachedBookRow> {
  final int id;

  /// The position in the list.
  final int position;
  final String json;

  /// How many recipes the book holds, as last counted; `null` if it wasn't.
  final int? recipeCount;

  /// When [recipeCount] was read, in milliseconds since the epoch.
  final int? recipeCountAt;
  const CachedBookRow({
    required this.id,
    required this.position,
    required this.json,
    this.recipeCount,
    this.recipeCountAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['position'] = Variable<int>(position);
    map['json'] = Variable<String>(json);
    if (!nullToAbsent || recipeCount != null) {
      map['recipe_count'] = Variable<int>(recipeCount);
    }
    if (!nullToAbsent || recipeCountAt != null) {
      map['recipe_count_at'] = Variable<int>(recipeCountAt);
    }
    return map;
  }

  CachedBooksCompanion toCompanion(bool nullToAbsent) {
    return CachedBooksCompanion(
      id: Value(id),
      position: Value(position),
      json: Value(json),
      recipeCount: recipeCount == null && nullToAbsent
          ? const Value.absent()
          : Value(recipeCount),
      recipeCountAt: recipeCountAt == null && nullToAbsent
          ? const Value.absent()
          : Value(recipeCountAt),
    );
  }

  factory CachedBookRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedBookRow(
      id: serializer.fromJson<int>(json['id']),
      position: serializer.fromJson<int>(json['position']),
      json: serializer.fromJson<String>(json['json']),
      recipeCount: serializer.fromJson<int?>(json['recipeCount']),
      recipeCountAt: serializer.fromJson<int?>(json['recipeCountAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'position': serializer.toJson<int>(position),
      'json': serializer.toJson<String>(json),
      'recipeCount': serializer.toJson<int?>(recipeCount),
      'recipeCountAt': serializer.toJson<int?>(recipeCountAt),
    };
  }

  CachedBookRow copyWith({
    int? id,
    int? position,
    String? json,
    Value<int?> recipeCount = const Value.absent(),
    Value<int?> recipeCountAt = const Value.absent(),
  }) => CachedBookRow(
    id: id ?? this.id,
    position: position ?? this.position,
    json: json ?? this.json,
    recipeCount: recipeCount.present ? recipeCount.value : this.recipeCount,
    recipeCountAt: recipeCountAt.present
        ? recipeCountAt.value
        : this.recipeCountAt,
  );
  CachedBookRow copyWithCompanion(CachedBooksCompanion data) {
    return CachedBookRow(
      id: data.id.present ? data.id.value : this.id,
      position: data.position.present ? data.position.value : this.position,
      json: data.json.present ? data.json.value : this.json,
      recipeCount: data.recipeCount.present
          ? data.recipeCount.value
          : this.recipeCount,
      recipeCountAt: data.recipeCountAt.present
          ? data.recipeCountAt.value
          : this.recipeCountAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedBookRow(')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('json: $json, ')
          ..write('recipeCount: $recipeCount, ')
          ..write('recipeCountAt: $recipeCountAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, position, json, recipeCount, recipeCountAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedBookRow &&
          other.id == this.id &&
          other.position == this.position &&
          other.json == this.json &&
          other.recipeCount == this.recipeCount &&
          other.recipeCountAt == this.recipeCountAt);
}

class CachedBooksCompanion extends UpdateCompanion<CachedBookRow> {
  final Value<int> id;
  final Value<int> position;
  final Value<String> json;
  final Value<int?> recipeCount;
  final Value<int?> recipeCountAt;
  const CachedBooksCompanion({
    this.id = const Value.absent(),
    this.position = const Value.absent(),
    this.json = const Value.absent(),
    this.recipeCount = const Value.absent(),
    this.recipeCountAt = const Value.absent(),
  });
  CachedBooksCompanion.insert({
    this.id = const Value.absent(),
    required int position,
    required String json,
    this.recipeCount = const Value.absent(),
    this.recipeCountAt = const Value.absent(),
  }) : position = Value(position),
       json = Value(json);
  static Insertable<CachedBookRow> custom({
    Expression<int>? id,
    Expression<int>? position,
    Expression<String>? json,
    Expression<int>? recipeCount,
    Expression<int>? recipeCountAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (position != null) 'position': position,
      if (json != null) 'json': json,
      if (recipeCount != null) 'recipe_count': recipeCount,
      if (recipeCountAt != null) 'recipe_count_at': recipeCountAt,
    });
  }

  CachedBooksCompanion copyWith({
    Value<int>? id,
    Value<int>? position,
    Value<String>? json,
    Value<int?>? recipeCount,
    Value<int?>? recipeCountAt,
  }) {
    return CachedBooksCompanion(
      id: id ?? this.id,
      position: position ?? this.position,
      json: json ?? this.json,
      recipeCount: recipeCount ?? this.recipeCount,
      recipeCountAt: recipeCountAt ?? this.recipeCountAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (recipeCount.present) {
      map['recipe_count'] = Variable<int>(recipeCount.value);
    }
    if (recipeCountAt.present) {
      map['recipe_count_at'] = Variable<int>(recipeCountAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedBooksCompanion(')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('json: $json, ')
          ..write('recipeCount: $recipeCount, ')
          ..write('recipeCountAt: $recipeCountAt')
          ..write(')'))
        .toString();
  }
}

class $CachedBookPagesTable extends CachedBookPages
    with TableInfo<$CachedBookPagesTable, CachedBookPageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedBookPagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<int> bookId = GeneratedColumn<int>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<int> page = GeneratedColumn<int>(
    'page',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageSizeMeta = const VerificationMeta(
    'pageSize',
  );
  @override
  late final GeneratedColumn<int> pageSize = GeneratedColumn<int>(
    'page_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalCountMeta = const VerificationMeta(
    'totalCount',
  );
  @override
  late final GeneratedColumn<int> totalCount = GeneratedColumn<int>(
    'total_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hasMoreMeta = const VerificationMeta(
    'hasMore',
  );
  @override
  late final GeneratedColumn<bool> hasMore = GeneratedColumn<bool>(
    'has_more',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_more" IN (0, 1))',
    ),
  );
  static const VerificationMeta _storedAtMeta = const VerificationMeta(
    'storedAt',
  );
  @override
  late final GeneratedColumn<int> storedAt = GeneratedColumn<int>(
    'stored_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    bookId,
    kind,
    page,
    pageSize,
    json,
    totalCount,
    hasMore,
    storedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_book_page';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedBookPageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('page')) {
      context.handle(
        _pageMeta,
        page.isAcceptableOrUnknown(data['page']!, _pageMeta),
      );
    } else if (isInserting) {
      context.missing(_pageMeta);
    }
    if (data.containsKey('page_size')) {
      context.handle(
        _pageSizeMeta,
        pageSize.isAcceptableOrUnknown(data['page_size']!, _pageSizeMeta),
      );
    } else if (isInserting) {
      context.missing(_pageSizeMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('total_count')) {
      context.handle(
        _totalCountMeta,
        totalCount.isAcceptableOrUnknown(data['total_count']!, _totalCountMeta),
      );
    } else if (isInserting) {
      context.missing(_totalCountMeta);
    }
    if (data.containsKey('has_more')) {
      context.handle(
        _hasMoreMeta,
        hasMore.isAcceptableOrUnknown(data['has_more']!, _hasMoreMeta),
      );
    } else if (isInserting) {
      context.missing(_hasMoreMeta);
    }
    if (data.containsKey('stored_at')) {
      context.handle(
        _storedAtMeta,
        storedAt.isAcceptableOrUnknown(data['stored_at']!, _storedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_storedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId, kind, page, pageSize};
  @override
  CachedBookPageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedBookPageRow(
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      page: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page'],
      )!,
      pageSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_size'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      totalCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_count'],
      )!,
      hasMore: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_more'],
      )!,
      storedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stored_at'],
      )!,
    );
  }

  @override
  $CachedBookPagesTable createAlias(String alias) {
    return $CachedBookPagesTable(attachedDatabase, alias);
  }
}

class CachedBookPageRow extends DataClass
    implements Insertable<CachedBookPageRow> {
  final int bookId;

  /// `added` for the recipes added to the book, `found` for those its saved
  /// search finds.
  final String kind;
  final int page;
  final int pageSize;
  final String json;
  final int totalCount;
  final bool hasMore;

  /// When the page was read from the server, in milliseconds since the
  /// epoch.
  final int storedAt;
  const CachedBookPageRow({
    required this.bookId,
    required this.kind,
    required this.page,
    required this.pageSize,
    required this.json,
    required this.totalCount,
    required this.hasMore,
    required this.storedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<int>(bookId);
    map['kind'] = Variable<String>(kind);
    map['page'] = Variable<int>(page);
    map['page_size'] = Variable<int>(pageSize);
    map['json'] = Variable<String>(json);
    map['total_count'] = Variable<int>(totalCount);
    map['has_more'] = Variable<bool>(hasMore);
    map['stored_at'] = Variable<int>(storedAt);
    return map;
  }

  CachedBookPagesCompanion toCompanion(bool nullToAbsent) {
    return CachedBookPagesCompanion(
      bookId: Value(bookId),
      kind: Value(kind),
      page: Value(page),
      pageSize: Value(pageSize),
      json: Value(json),
      totalCount: Value(totalCount),
      hasMore: Value(hasMore),
      storedAt: Value(storedAt),
    );
  }

  factory CachedBookPageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedBookPageRow(
      bookId: serializer.fromJson<int>(json['bookId']),
      kind: serializer.fromJson<String>(json['kind']),
      page: serializer.fromJson<int>(json['page']),
      pageSize: serializer.fromJson<int>(json['pageSize']),
      json: serializer.fromJson<String>(json['json']),
      totalCount: serializer.fromJson<int>(json['totalCount']),
      hasMore: serializer.fromJson<bool>(json['hasMore']),
      storedAt: serializer.fromJson<int>(json['storedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bookId': serializer.toJson<int>(bookId),
      'kind': serializer.toJson<String>(kind),
      'page': serializer.toJson<int>(page),
      'pageSize': serializer.toJson<int>(pageSize),
      'json': serializer.toJson<String>(json),
      'totalCount': serializer.toJson<int>(totalCount),
      'hasMore': serializer.toJson<bool>(hasMore),
      'storedAt': serializer.toJson<int>(storedAt),
    };
  }

  CachedBookPageRow copyWith({
    int? bookId,
    String? kind,
    int? page,
    int? pageSize,
    String? json,
    int? totalCount,
    bool? hasMore,
    int? storedAt,
  }) => CachedBookPageRow(
    bookId: bookId ?? this.bookId,
    kind: kind ?? this.kind,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    json: json ?? this.json,
    totalCount: totalCount ?? this.totalCount,
    hasMore: hasMore ?? this.hasMore,
    storedAt: storedAt ?? this.storedAt,
  );
  CachedBookPageRow copyWithCompanion(CachedBookPagesCompanion data) {
    return CachedBookPageRow(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      kind: data.kind.present ? data.kind.value : this.kind,
      page: data.page.present ? data.page.value : this.page,
      pageSize: data.pageSize.present ? data.pageSize.value : this.pageSize,
      json: data.json.present ? data.json.value : this.json,
      totalCount: data.totalCount.present
          ? data.totalCount.value
          : this.totalCount,
      hasMore: data.hasMore.present ? data.hasMore.value : this.hasMore,
      storedAt: data.storedAt.present ? data.storedAt.value : this.storedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedBookPageRow(')
          ..write('bookId: $bookId, ')
          ..write('kind: $kind, ')
          ..write('page: $page, ')
          ..write('pageSize: $pageSize, ')
          ..write('json: $json, ')
          ..write('totalCount: $totalCount, ')
          ..write('hasMore: $hasMore, ')
          ..write('storedAt: $storedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    bookId,
    kind,
    page,
    pageSize,
    json,
    totalCount,
    hasMore,
    storedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedBookPageRow &&
          other.bookId == this.bookId &&
          other.kind == this.kind &&
          other.page == this.page &&
          other.pageSize == this.pageSize &&
          other.json == this.json &&
          other.totalCount == this.totalCount &&
          other.hasMore == this.hasMore &&
          other.storedAt == this.storedAt);
}

class CachedBookPagesCompanion extends UpdateCompanion<CachedBookPageRow> {
  final Value<int> bookId;
  final Value<String> kind;
  final Value<int> page;
  final Value<int> pageSize;
  final Value<String> json;
  final Value<int> totalCount;
  final Value<bool> hasMore;
  final Value<int> storedAt;
  final Value<int> rowid;
  const CachedBookPagesCompanion({
    this.bookId = const Value.absent(),
    this.kind = const Value.absent(),
    this.page = const Value.absent(),
    this.pageSize = const Value.absent(),
    this.json = const Value.absent(),
    this.totalCount = const Value.absent(),
    this.hasMore = const Value.absent(),
    this.storedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedBookPagesCompanion.insert({
    required int bookId,
    required String kind,
    required int page,
    required int pageSize,
    required String json,
    required int totalCount,
    required bool hasMore,
    required int storedAt,
    this.rowid = const Value.absent(),
  }) : bookId = Value(bookId),
       kind = Value(kind),
       page = Value(page),
       pageSize = Value(pageSize),
       json = Value(json),
       totalCount = Value(totalCount),
       hasMore = Value(hasMore),
       storedAt = Value(storedAt);
  static Insertable<CachedBookPageRow> custom({
    Expression<int>? bookId,
    Expression<String>? kind,
    Expression<int>? page,
    Expression<int>? pageSize,
    Expression<String>? json,
    Expression<int>? totalCount,
    Expression<bool>? hasMore,
    Expression<int>? storedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (kind != null) 'kind': kind,
      if (page != null) 'page': page,
      if (pageSize != null) 'page_size': pageSize,
      if (json != null) 'json': json,
      if (totalCount != null) 'total_count': totalCount,
      if (hasMore != null) 'has_more': hasMore,
      if (storedAt != null) 'stored_at': storedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedBookPagesCompanion copyWith({
    Value<int>? bookId,
    Value<String>? kind,
    Value<int>? page,
    Value<int>? pageSize,
    Value<String>? json,
    Value<int>? totalCount,
    Value<bool>? hasMore,
    Value<int>? storedAt,
    Value<int>? rowid,
  }) {
    return CachedBookPagesCompanion(
      bookId: bookId ?? this.bookId,
      kind: kind ?? this.kind,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      json: json ?? this.json,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      storedAt: storedAt ?? this.storedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<int>(bookId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (page.present) {
      map['page'] = Variable<int>(page.value);
    }
    if (pageSize.present) {
      map['page_size'] = Variable<int>(pageSize.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (totalCount.present) {
      map['total_count'] = Variable<int>(totalCount.value);
    }
    if (hasMore.present) {
      map['has_more'] = Variable<bool>(hasMore.value);
    }
    if (storedAt.present) {
      map['stored_at'] = Variable<int>(storedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedBookPagesCompanion(')
          ..write('bookId: $bookId, ')
          ..write('kind: $kind, ')
          ..write('page: $page, ')
          ..write('pageSize: $pageSize, ')
          ..write('json: $json, ')
          ..write('totalCount: $totalCount, ')
          ..write('hasMore: $hasMore, ')
          ..write('storedAt: $storedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedCookHistoriesTable extends CachedCookHistories
    with TableInfo<$CachedCookHistoriesTable, CachedCookHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedCookHistoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _recipeIdMeta = const VerificationMeta(
    'recipeId',
  );
  @override
  late final GeneratedColumn<int> recipeId = GeneratedColumn<int>(
    'recipe_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storedAtMeta = const VerificationMeta(
    'storedAt',
  );
  @override
  late final GeneratedColumn<int> storedAt = GeneratedColumn<int>(
    'stored_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [recipeId, json, storedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_cook_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedCookHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('recipe_id')) {
      context.handle(
        _recipeIdMeta,
        recipeId.isAcceptableOrUnknown(data['recipe_id']!, _recipeIdMeta),
      );
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('stored_at')) {
      context.handle(
        _storedAtMeta,
        storedAt.isAcceptableOrUnknown(data['stored_at']!, _storedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_storedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {recipeId};
  @override
  CachedCookHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedCookHistoryRow(
      recipeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipe_id'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      storedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stored_at'],
      )!,
    );
  }

  @override
  $CachedCookHistoriesTable createAlias(String alias) {
    return $CachedCookHistoriesTable(attachedDatabase, alias);
  }
}

class CachedCookHistoryRow extends DataClass
    implements Insertable<CachedCookHistoryRow> {
  final int recipeId;
  final String json;

  /// When it was read from the server, in milliseconds since the epoch.
  final int storedAt;
  const CachedCookHistoryRow({
    required this.recipeId,
    required this.json,
    required this.storedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['recipe_id'] = Variable<int>(recipeId);
    map['json'] = Variable<String>(json);
    map['stored_at'] = Variable<int>(storedAt);
    return map;
  }

  CachedCookHistoriesCompanion toCompanion(bool nullToAbsent) {
    return CachedCookHistoriesCompanion(
      recipeId: Value(recipeId),
      json: Value(json),
      storedAt: Value(storedAt),
    );
  }

  factory CachedCookHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedCookHistoryRow(
      recipeId: serializer.fromJson<int>(json['recipeId']),
      json: serializer.fromJson<String>(json['json']),
      storedAt: serializer.fromJson<int>(json['storedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'recipeId': serializer.toJson<int>(recipeId),
      'json': serializer.toJson<String>(json),
      'storedAt': serializer.toJson<int>(storedAt),
    };
  }

  CachedCookHistoryRow copyWith({int? recipeId, String? json, int? storedAt}) =>
      CachedCookHistoryRow(
        recipeId: recipeId ?? this.recipeId,
        json: json ?? this.json,
        storedAt: storedAt ?? this.storedAt,
      );
  CachedCookHistoryRow copyWithCompanion(CachedCookHistoriesCompanion data) {
    return CachedCookHistoryRow(
      recipeId: data.recipeId.present ? data.recipeId.value : this.recipeId,
      json: data.json.present ? data.json.value : this.json,
      storedAt: data.storedAt.present ? data.storedAt.value : this.storedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedCookHistoryRow(')
          ..write('recipeId: $recipeId, ')
          ..write('json: $json, ')
          ..write('storedAt: $storedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(recipeId, json, storedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedCookHistoryRow &&
          other.recipeId == this.recipeId &&
          other.json == this.json &&
          other.storedAt == this.storedAt);
}

class CachedCookHistoriesCompanion
    extends UpdateCompanion<CachedCookHistoryRow> {
  final Value<int> recipeId;
  final Value<String> json;
  final Value<int> storedAt;
  const CachedCookHistoriesCompanion({
    this.recipeId = const Value.absent(),
    this.json = const Value.absent(),
    this.storedAt = const Value.absent(),
  });
  CachedCookHistoriesCompanion.insert({
    this.recipeId = const Value.absent(),
    required String json,
    required int storedAt,
  }) : json = Value(json),
       storedAt = Value(storedAt);
  static Insertable<CachedCookHistoryRow> custom({
    Expression<int>? recipeId,
    Expression<String>? json,
    Expression<int>? storedAt,
  }) {
    return RawValuesInsertable({
      if (recipeId != null) 'recipe_id': recipeId,
      if (json != null) 'json': json,
      if (storedAt != null) 'stored_at': storedAt,
    });
  }

  CachedCookHistoriesCompanion copyWith({
    Value<int>? recipeId,
    Value<String>? json,
    Value<int>? storedAt,
  }) {
    return CachedCookHistoriesCompanion(
      recipeId: recipeId ?? this.recipeId,
      json: json ?? this.json,
      storedAt: storedAt ?? this.storedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (recipeId.present) {
      map['recipe_id'] = Variable<int>(recipeId.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (storedAt.present) {
      map['stored_at'] = Variable<int>(storedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedCookHistoriesCompanion(')
          ..write('recipeId: $recipeId, ')
          ..write('json: $json, ')
          ..write('storedAt: $storedAt')
          ..write(')'))
        .toString();
  }
}

class $CachedValuesTable extends CachedValues
    with TableInfo<$CachedValuesTable, CachedValueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedValuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, json];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_value';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedValueRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  CachedValueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedValueRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
    );
  }

  @override
  $CachedValuesTable createAlias(String alias) {
    return $CachedValuesTable(attachedDatabase, alias);
  }
}

class CachedValueRow extends DataClass implements Insertable<CachedValueRow> {
  final String key;
  final String json;
  const CachedValueRow({required this.key, required this.json});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['json'] = Variable<String>(json);
    return map;
  }

  CachedValuesCompanion toCompanion(bool nullToAbsent) {
    return CachedValuesCompanion(key: Value(key), json: Value(json));
  }

  factory CachedValueRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedValueRow(
      key: serializer.fromJson<String>(json['key']),
      json: serializer.fromJson<String>(json['json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'json': serializer.toJson<String>(json),
    };
  }

  CachedValueRow copyWith({String? key, String? json}) =>
      CachedValueRow(key: key ?? this.key, json: json ?? this.json);
  CachedValueRow copyWithCompanion(CachedValuesCompanion data) {
    return CachedValueRow(
      key: data.key.present ? data.key.value : this.key,
      json: data.json.present ? data.json.value : this.json,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedValueRow(')
          ..write('key: $key, ')
          ..write('json: $json')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, json);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedValueRow &&
          other.key == this.key &&
          other.json == this.json);
}

class CachedValuesCompanion extends UpdateCompanion<CachedValueRow> {
  final Value<String> key;
  final Value<String> json;
  final Value<int> rowid;
  const CachedValuesCompanion({
    this.key = const Value.absent(),
    this.json = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedValuesCompanion.insert({
    required String key,
    required String json,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       json = Value(json);
  static Insertable<CachedValueRow> custom({
    Expression<String>? key,
    Expression<String>? json,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (json != null) 'json': json,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedValuesCompanion copyWith({
    Value<String>? key,
    Value<String>? json,
    Value<int>? rowid,
  }) {
    return CachedValuesCompanion(
      key: key ?? this.key,
      json: json ?? this.json,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedValuesCompanion(')
          ..write('key: $key, ')
          ..write('json: $json, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EditorDraftsTable extends EditorDrafts
    with TableInfo<$EditorDraftsTable, EditorDraftRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EditorDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _recipeIdMeta = const VerificationMeta(
    'recipeId',
  );
  @override
  late final GeneratedColumn<int> recipeId = GeneratedColumn<int>(
    'recipe_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedAtMeta = const VerificationMeta(
    'savedAt',
  );
  @override
  late final GeneratedColumn<DateTime> savedAt = GeneratedColumn<DateTime>(
    'saved_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUpdatedAtMeta = const VerificationMeta(
    'baseUpdatedAt',
  );
  @override
  late final GeneratedColumn<int> baseUpdatedAt = GeneratedColumn<int>(
    'base_updated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasPicturesMeta = const VerificationMeta(
    'hasPictures',
  );
  @override
  late final GeneratedColumn<bool> hasPictures = GeneratedColumn<bool>(
    'has_pictures',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_pictures" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _imageBytesMeta = const VerificationMeta(
    'imageBytes',
  );
  @override
  late final GeneratedColumn<Uint8List> imageBytes = GeneratedColumn<Uint8List>(
    'image_bytes',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageFileNameMeta = const VerificationMeta(
    'imageFileName',
  );
  @override
  late final GeneratedColumn<String> imageFileName = GeneratedColumn<String>(
    'image_file_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageMimeTypeMeta = const VerificationMeta(
    'imageMimeType',
  );
  @override
  late final GeneratedColumn<String> imageMimeType = GeneratedColumn<String>(
    'image_mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _removeImageMeta = const VerificationMeta(
    'removeImage',
  );
  @override
  late final GeneratedColumn<bool> removeImage = GeneratedColumn<bool>(
    'remove_image',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remove_image" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    recipeId,
    json,
    savedAt,
    baseUpdatedAt,
    hasPictures,
    imageBytes,
    imageFileName,
    imageMimeType,
    removeImage,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'editor_draft';
  @override
  VerificationContext validateIntegrity(
    Insertable<EditorDraftRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('recipe_id')) {
      context.handle(
        _recipeIdMeta,
        recipeId.isAcceptableOrUnknown(data['recipe_id']!, _recipeIdMeta),
      );
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('saved_at')) {
      context.handle(
        _savedAtMeta,
        savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_savedAtMeta);
    }
    if (data.containsKey('base_updated_at')) {
      context.handle(
        _baseUpdatedAtMeta,
        baseUpdatedAt.isAcceptableOrUnknown(
          data['base_updated_at']!,
          _baseUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('has_pictures')) {
      context.handle(
        _hasPicturesMeta,
        hasPictures.isAcceptableOrUnknown(
          data['has_pictures']!,
          _hasPicturesMeta,
        ),
      );
    }
    if (data.containsKey('image_bytes')) {
      context.handle(
        _imageBytesMeta,
        imageBytes.isAcceptableOrUnknown(data['image_bytes']!, _imageBytesMeta),
      );
    }
    if (data.containsKey('image_file_name')) {
      context.handle(
        _imageFileNameMeta,
        imageFileName.isAcceptableOrUnknown(
          data['image_file_name']!,
          _imageFileNameMeta,
        ),
      );
    }
    if (data.containsKey('image_mime_type')) {
      context.handle(
        _imageMimeTypeMeta,
        imageMimeType.isAcceptableOrUnknown(
          data['image_mime_type']!,
          _imageMimeTypeMeta,
        ),
      );
    }
    if (data.containsKey('remove_image')) {
      context.handle(
        _removeImageMeta,
        removeImage.isAcceptableOrUnknown(
          data['remove_image']!,
          _removeImageMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_removeImageMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {recipeId};
  @override
  EditorDraftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EditorDraftRow(
      recipeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipe_id'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      savedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}saved_at'],
      )!,
      baseUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_updated_at'],
      ),
      hasPictures: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_pictures'],
      )!,
      imageBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}image_bytes'],
      ),
      imageFileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_file_name'],
      ),
      imageMimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_mime_type'],
      ),
      removeImage: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}remove_image'],
      )!,
    );
  }

  @override
  $EditorDraftsTable createAlias(String alias) {
    return $EditorDraftsTable(attachedDatabase, alias);
  }
}

class EditorDraftRow extends DataClass implements Insertable<EditorDraftRow> {
  /// The recipe's id; [newRecipeDraftId] for a new recipe.
  final int recipeId;

  /// The `RecipeDraft` as JSON.
  final String json;
  final DateTime savedAt;

  /// `StoredDraft.baseUpdatedAt` in microseconds since the epoch: exact,
  /// to compare with the recipe's (a date time column keeps only seconds).
  final int? baseUpdatedAt;

  /// Whether [EditorDraftPictures] has its pictures; `false` if they weren't
  /// changed.
  final bool hasPictures;

  /// Up to version 8: a photo chosen to replace the recipe's, with its name
  /// and type, or that it is removed. Read for older drafts, never written.
  final Uint8List? imageBytes;
  final String? imageFileName;
  final String? imageMimeType;
  final bool removeImage;
  const EditorDraftRow({
    required this.recipeId,
    required this.json,
    required this.savedAt,
    this.baseUpdatedAt,
    required this.hasPictures,
    this.imageBytes,
    this.imageFileName,
    this.imageMimeType,
    required this.removeImage,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['recipe_id'] = Variable<int>(recipeId);
    map['json'] = Variable<String>(json);
    map['saved_at'] = Variable<DateTime>(savedAt);
    if (!nullToAbsent || baseUpdatedAt != null) {
      map['base_updated_at'] = Variable<int>(baseUpdatedAt);
    }
    map['has_pictures'] = Variable<bool>(hasPictures);
    if (!nullToAbsent || imageBytes != null) {
      map['image_bytes'] = Variable<Uint8List>(imageBytes);
    }
    if (!nullToAbsent || imageFileName != null) {
      map['image_file_name'] = Variable<String>(imageFileName);
    }
    if (!nullToAbsent || imageMimeType != null) {
      map['image_mime_type'] = Variable<String>(imageMimeType);
    }
    map['remove_image'] = Variable<bool>(removeImage);
    return map;
  }

  EditorDraftsCompanion toCompanion(bool nullToAbsent) {
    return EditorDraftsCompanion(
      recipeId: Value(recipeId),
      json: Value(json),
      savedAt: Value(savedAt),
      baseUpdatedAt: baseUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(baseUpdatedAt),
      hasPictures: Value(hasPictures),
      imageBytes: imageBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(imageBytes),
      imageFileName: imageFileName == null && nullToAbsent
          ? const Value.absent()
          : Value(imageFileName),
      imageMimeType: imageMimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(imageMimeType),
      removeImage: Value(removeImage),
    );
  }

  factory EditorDraftRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EditorDraftRow(
      recipeId: serializer.fromJson<int>(json['recipeId']),
      json: serializer.fromJson<String>(json['json']),
      savedAt: serializer.fromJson<DateTime>(json['savedAt']),
      baseUpdatedAt: serializer.fromJson<int?>(json['baseUpdatedAt']),
      hasPictures: serializer.fromJson<bool>(json['hasPictures']),
      imageBytes: serializer.fromJson<Uint8List?>(json['imageBytes']),
      imageFileName: serializer.fromJson<String?>(json['imageFileName']),
      imageMimeType: serializer.fromJson<String?>(json['imageMimeType']),
      removeImage: serializer.fromJson<bool>(json['removeImage']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'recipeId': serializer.toJson<int>(recipeId),
      'json': serializer.toJson<String>(json),
      'savedAt': serializer.toJson<DateTime>(savedAt),
      'baseUpdatedAt': serializer.toJson<int?>(baseUpdatedAt),
      'hasPictures': serializer.toJson<bool>(hasPictures),
      'imageBytes': serializer.toJson<Uint8List?>(imageBytes),
      'imageFileName': serializer.toJson<String?>(imageFileName),
      'imageMimeType': serializer.toJson<String?>(imageMimeType),
      'removeImage': serializer.toJson<bool>(removeImage),
    };
  }

  EditorDraftRow copyWith({
    int? recipeId,
    String? json,
    DateTime? savedAt,
    Value<int?> baseUpdatedAt = const Value.absent(),
    bool? hasPictures,
    Value<Uint8List?> imageBytes = const Value.absent(),
    Value<String?> imageFileName = const Value.absent(),
    Value<String?> imageMimeType = const Value.absent(),
    bool? removeImage,
  }) => EditorDraftRow(
    recipeId: recipeId ?? this.recipeId,
    json: json ?? this.json,
    savedAt: savedAt ?? this.savedAt,
    baseUpdatedAt: baseUpdatedAt.present
        ? baseUpdatedAt.value
        : this.baseUpdatedAt,
    hasPictures: hasPictures ?? this.hasPictures,
    imageBytes: imageBytes.present ? imageBytes.value : this.imageBytes,
    imageFileName: imageFileName.present
        ? imageFileName.value
        : this.imageFileName,
    imageMimeType: imageMimeType.present
        ? imageMimeType.value
        : this.imageMimeType,
    removeImage: removeImage ?? this.removeImage,
  );
  EditorDraftRow copyWithCompanion(EditorDraftsCompanion data) {
    return EditorDraftRow(
      recipeId: data.recipeId.present ? data.recipeId.value : this.recipeId,
      json: data.json.present ? data.json.value : this.json,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
      baseUpdatedAt: data.baseUpdatedAt.present
          ? data.baseUpdatedAt.value
          : this.baseUpdatedAt,
      hasPictures: data.hasPictures.present
          ? data.hasPictures.value
          : this.hasPictures,
      imageBytes: data.imageBytes.present
          ? data.imageBytes.value
          : this.imageBytes,
      imageFileName: data.imageFileName.present
          ? data.imageFileName.value
          : this.imageFileName,
      imageMimeType: data.imageMimeType.present
          ? data.imageMimeType.value
          : this.imageMimeType,
      removeImage: data.removeImage.present
          ? data.removeImage.value
          : this.removeImage,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EditorDraftRow(')
          ..write('recipeId: $recipeId, ')
          ..write('json: $json, ')
          ..write('savedAt: $savedAt, ')
          ..write('baseUpdatedAt: $baseUpdatedAt, ')
          ..write('hasPictures: $hasPictures, ')
          ..write('imageBytes: $imageBytes, ')
          ..write('imageFileName: $imageFileName, ')
          ..write('imageMimeType: $imageMimeType, ')
          ..write('removeImage: $removeImage')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    recipeId,
    json,
    savedAt,
    baseUpdatedAt,
    hasPictures,
    $driftBlobEquality.hash(imageBytes),
    imageFileName,
    imageMimeType,
    removeImage,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EditorDraftRow &&
          other.recipeId == this.recipeId &&
          other.json == this.json &&
          other.savedAt == this.savedAt &&
          other.baseUpdatedAt == this.baseUpdatedAt &&
          other.hasPictures == this.hasPictures &&
          $driftBlobEquality.equals(other.imageBytes, this.imageBytes) &&
          other.imageFileName == this.imageFileName &&
          other.imageMimeType == this.imageMimeType &&
          other.removeImage == this.removeImage);
}

class EditorDraftsCompanion extends UpdateCompanion<EditorDraftRow> {
  final Value<int> recipeId;
  final Value<String> json;
  final Value<DateTime> savedAt;
  final Value<int?> baseUpdatedAt;
  final Value<bool> hasPictures;
  final Value<Uint8List?> imageBytes;
  final Value<String?> imageFileName;
  final Value<String?> imageMimeType;
  final Value<bool> removeImage;
  const EditorDraftsCompanion({
    this.recipeId = const Value.absent(),
    this.json = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.baseUpdatedAt = const Value.absent(),
    this.hasPictures = const Value.absent(),
    this.imageBytes = const Value.absent(),
    this.imageFileName = const Value.absent(),
    this.imageMimeType = const Value.absent(),
    this.removeImage = const Value.absent(),
  });
  EditorDraftsCompanion.insert({
    this.recipeId = const Value.absent(),
    required String json,
    required DateTime savedAt,
    this.baseUpdatedAt = const Value.absent(),
    this.hasPictures = const Value.absent(),
    this.imageBytes = const Value.absent(),
    this.imageFileName = const Value.absent(),
    this.imageMimeType = const Value.absent(),
    required bool removeImage,
  }) : json = Value(json),
       savedAt = Value(savedAt),
       removeImage = Value(removeImage);
  static Insertable<EditorDraftRow> custom({
    Expression<int>? recipeId,
    Expression<String>? json,
    Expression<DateTime>? savedAt,
    Expression<int>? baseUpdatedAt,
    Expression<bool>? hasPictures,
    Expression<Uint8List>? imageBytes,
    Expression<String>? imageFileName,
    Expression<String>? imageMimeType,
    Expression<bool>? removeImage,
  }) {
    return RawValuesInsertable({
      if (recipeId != null) 'recipe_id': recipeId,
      if (json != null) 'json': json,
      if (savedAt != null) 'saved_at': savedAt,
      if (baseUpdatedAt != null) 'base_updated_at': baseUpdatedAt,
      if (hasPictures != null) 'has_pictures': hasPictures,
      if (imageBytes != null) 'image_bytes': imageBytes,
      if (imageFileName != null) 'image_file_name': imageFileName,
      if (imageMimeType != null) 'image_mime_type': imageMimeType,
      if (removeImage != null) 'remove_image': removeImage,
    });
  }

  EditorDraftsCompanion copyWith({
    Value<int>? recipeId,
    Value<String>? json,
    Value<DateTime>? savedAt,
    Value<int?>? baseUpdatedAt,
    Value<bool>? hasPictures,
    Value<Uint8List?>? imageBytes,
    Value<String?>? imageFileName,
    Value<String?>? imageMimeType,
    Value<bool>? removeImage,
  }) {
    return EditorDraftsCompanion(
      recipeId: recipeId ?? this.recipeId,
      json: json ?? this.json,
      savedAt: savedAt ?? this.savedAt,
      baseUpdatedAt: baseUpdatedAt ?? this.baseUpdatedAt,
      hasPictures: hasPictures ?? this.hasPictures,
      imageBytes: imageBytes ?? this.imageBytes,
      imageFileName: imageFileName ?? this.imageFileName,
      imageMimeType: imageMimeType ?? this.imageMimeType,
      removeImage: removeImage ?? this.removeImage,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (recipeId.present) {
      map['recipe_id'] = Variable<int>(recipeId.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<DateTime>(savedAt.value);
    }
    if (baseUpdatedAt.present) {
      map['base_updated_at'] = Variable<int>(baseUpdatedAt.value);
    }
    if (hasPictures.present) {
      map['has_pictures'] = Variable<bool>(hasPictures.value);
    }
    if (imageBytes.present) {
      map['image_bytes'] = Variable<Uint8List>(imageBytes.value);
    }
    if (imageFileName.present) {
      map['image_file_name'] = Variable<String>(imageFileName.value);
    }
    if (imageMimeType.present) {
      map['image_mime_type'] = Variable<String>(imageMimeType.value);
    }
    if (removeImage.present) {
      map['remove_image'] = Variable<bool>(removeImage.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EditorDraftsCompanion(')
          ..write('recipeId: $recipeId, ')
          ..write('json: $json, ')
          ..write('savedAt: $savedAt, ')
          ..write('baseUpdatedAt: $baseUpdatedAt, ')
          ..write('hasPictures: $hasPictures, ')
          ..write('imageBytes: $imageBytes, ')
          ..write('imageFileName: $imageFileName, ')
          ..write('imageMimeType: $imageMimeType, ')
          ..write('removeImage: $removeImage')
          ..write(')'))
        .toString();
  }
}

class $EditorDraftPicturesTable extends EditorDraftPictures
    with TableInfo<$EditorDraftPicturesTable, EditorDraftPictureRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EditorDraftPicturesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _recipeIdMeta = const VerificationMeta(
    'recipeId',
  );
  @override
  late final GeneratedColumn<int> recipeId = GeneratedColumn<int>(
    'recipe_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uploadMeta = const VerificationMeta('upload');
  @override
  late final GeneratedColumn<Uint8List> upload = GeneratedColumn<Uint8List>(
    'upload',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originalMeta = const VerificationMeta(
    'original',
  );
  @override
  late final GeneratedColumn<Uint8List> original = GeneratedColumn<Uint8List>(
    'original',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    recipeId,
    position,
    json,
    upload,
    original,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'editor_draft_picture';
  @override
  VerificationContext validateIntegrity(
    Insertable<EditorDraftPictureRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('recipe_id')) {
      context.handle(
        _recipeIdMeta,
        recipeId.isAcceptableOrUnknown(data['recipe_id']!, _recipeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recipeIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('upload')) {
      context.handle(
        _uploadMeta,
        upload.isAcceptableOrUnknown(data['upload']!, _uploadMeta),
      );
    }
    if (data.containsKey('original')) {
      context.handle(
        _originalMeta,
        original.isAcceptableOrUnknown(data['original']!, _originalMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {recipeId, position};
  @override
  EditorDraftPictureRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EditorDraftPictureRow(
      recipeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipe_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      upload: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}upload'],
      ),
      original: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}original'],
      ),
    );
  }

  @override
  $EditorDraftPicturesTable createAlias(String alias) {
    return $EditorDraftPicturesTable(attachedDatabase, alias);
  }
}

class EditorDraftPictureRow extends DataClass
    implements Insertable<EditorDraftPictureRow> {
  /// The `EditorDrafts.recipeId`.
  final int recipeId;
  final int position;

  /// The `DraftPicture` without its photos as JSON (`DraftCache`).
  final String json;

  /// A new photo or part of one, and the whole photo it was cut from.
  final Uint8List? upload;
  final Uint8List? original;
  const EditorDraftPictureRow({
    required this.recipeId,
    required this.position,
    required this.json,
    this.upload,
    this.original,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['recipe_id'] = Variable<int>(recipeId);
    map['position'] = Variable<int>(position);
    map['json'] = Variable<String>(json);
    if (!nullToAbsent || upload != null) {
      map['upload'] = Variable<Uint8List>(upload);
    }
    if (!nullToAbsent || original != null) {
      map['original'] = Variable<Uint8List>(original);
    }
    return map;
  }

  EditorDraftPicturesCompanion toCompanion(bool nullToAbsent) {
    return EditorDraftPicturesCompanion(
      recipeId: Value(recipeId),
      position: Value(position),
      json: Value(json),
      upload: upload == null && nullToAbsent
          ? const Value.absent()
          : Value(upload),
      original: original == null && nullToAbsent
          ? const Value.absent()
          : Value(original),
    );
  }

  factory EditorDraftPictureRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EditorDraftPictureRow(
      recipeId: serializer.fromJson<int>(json['recipeId']),
      position: serializer.fromJson<int>(json['position']),
      json: serializer.fromJson<String>(json['json']),
      upload: serializer.fromJson<Uint8List?>(json['upload']),
      original: serializer.fromJson<Uint8List?>(json['original']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'recipeId': serializer.toJson<int>(recipeId),
      'position': serializer.toJson<int>(position),
      'json': serializer.toJson<String>(json),
      'upload': serializer.toJson<Uint8List?>(upload),
      'original': serializer.toJson<Uint8List?>(original),
    };
  }

  EditorDraftPictureRow copyWith({
    int? recipeId,
    int? position,
    String? json,
    Value<Uint8List?> upload = const Value.absent(),
    Value<Uint8List?> original = const Value.absent(),
  }) => EditorDraftPictureRow(
    recipeId: recipeId ?? this.recipeId,
    position: position ?? this.position,
    json: json ?? this.json,
    upload: upload.present ? upload.value : this.upload,
    original: original.present ? original.value : this.original,
  );
  EditorDraftPictureRow copyWithCompanion(EditorDraftPicturesCompanion data) {
    return EditorDraftPictureRow(
      recipeId: data.recipeId.present ? data.recipeId.value : this.recipeId,
      position: data.position.present ? data.position.value : this.position,
      json: data.json.present ? data.json.value : this.json,
      upload: data.upload.present ? data.upload.value : this.upload,
      original: data.original.present ? data.original.value : this.original,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EditorDraftPictureRow(')
          ..write('recipeId: $recipeId, ')
          ..write('position: $position, ')
          ..write('json: $json, ')
          ..write('upload: $upload, ')
          ..write('original: $original')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    recipeId,
    position,
    json,
    $driftBlobEquality.hash(upload),
    $driftBlobEquality.hash(original),
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EditorDraftPictureRow &&
          other.recipeId == this.recipeId &&
          other.position == this.position &&
          other.json == this.json &&
          $driftBlobEquality.equals(other.upload, this.upload) &&
          $driftBlobEquality.equals(other.original, this.original));
}

class EditorDraftPicturesCompanion
    extends UpdateCompanion<EditorDraftPictureRow> {
  final Value<int> recipeId;
  final Value<int> position;
  final Value<String> json;
  final Value<Uint8List?> upload;
  final Value<Uint8List?> original;
  final Value<int> rowid;
  const EditorDraftPicturesCompanion({
    this.recipeId = const Value.absent(),
    this.position = const Value.absent(),
    this.json = const Value.absent(),
    this.upload = const Value.absent(),
    this.original = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EditorDraftPicturesCompanion.insert({
    required int recipeId,
    required int position,
    required String json,
    this.upload = const Value.absent(),
    this.original = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : recipeId = Value(recipeId),
       position = Value(position),
       json = Value(json);
  static Insertable<EditorDraftPictureRow> custom({
    Expression<int>? recipeId,
    Expression<int>? position,
    Expression<String>? json,
    Expression<Uint8List>? upload,
    Expression<Uint8List>? original,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (recipeId != null) 'recipe_id': recipeId,
      if (position != null) 'position': position,
      if (json != null) 'json': json,
      if (upload != null) 'upload': upload,
      if (original != null) 'original': original,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EditorDraftPicturesCompanion copyWith({
    Value<int>? recipeId,
    Value<int>? position,
    Value<String>? json,
    Value<Uint8List?>? upload,
    Value<Uint8List?>? original,
    Value<int>? rowid,
  }) {
    return EditorDraftPicturesCompanion(
      recipeId: recipeId ?? this.recipeId,
      position: position ?? this.position,
      json: json ?? this.json,
      upload: upload ?? this.upload,
      original: original ?? this.original,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (recipeId.present) {
      map['recipe_id'] = Variable<int>(recipeId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (upload.present) {
      map['upload'] = Variable<Uint8List>(upload.value);
    }
    if (original.present) {
      map['original'] = Variable<Uint8List>(original.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EditorDraftPicturesCompanion(')
          ..write('recipeId: $recipeId, ')
          ..write('position: $position, ')
          ..write('json: $json, ')
          ..write('upload: $upload, ')
          ..write('original: $original, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingShoppingChecksTable extends PendingShoppingChecks
    with TableInfo<$PendingShoppingChecksTable, PendingShoppingCheckRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingShoppingChecksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _serverMeta = const VerificationMeta('server');
  @override
  late final GeneratedColumn<String> server = GeneratedColumn<String>(
    'server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checkedMeta = const VerificationMeta(
    'checked',
  );
  @override
  late final GeneratedColumn<bool> checked = GeneratedColumn<bool>(
    'checked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("checked" IN (0, 1))',
    ),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [server, entryId, checked, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_shopping_check';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingShoppingCheckRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('server')) {
      context.handle(
        _serverMeta,
        server.isAcceptableOrUnknown(data['server']!, _serverMeta),
      );
    } else if (isInserting) {
      context.missing(_serverMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('checked')) {
      context.handle(
        _checkedMeta,
        checked.isAcceptableOrUnknown(data['checked']!, _checkedMeta),
      );
    } else if (isInserting) {
      context.missing(_checkedMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {server, entryId};
  @override
  PendingShoppingCheckRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingShoppingCheckRow(
      server: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entry_id'],
      )!,
      checked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}checked'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at'],
      )!,
    );
  }

  @override
  $PendingShoppingChecksTable createAlias(String alias) {
    return $PendingShoppingChecksTable(attachedDatabase, alias);
  }
}

class PendingShoppingCheckRow extends DataClass
    implements Insertable<PendingShoppingCheckRow> {
  /// The server the entry is on, as `TandoorConnection.serverUrl`.
  final String server;

  /// The shopping list entry's id.
  final int entryId;

  /// The state to send: checked off, or back on the list.
  final bool checked;

  /// When it was set, in microseconds since the epoch (UTC).
  final int at;
  const PendingShoppingCheckRow({
    required this.server,
    required this.entryId,
    required this.checked,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['server'] = Variable<String>(server);
    map['entry_id'] = Variable<int>(entryId);
    map['checked'] = Variable<bool>(checked);
    map['at'] = Variable<int>(at);
    return map;
  }

  PendingShoppingChecksCompanion toCompanion(bool nullToAbsent) {
    return PendingShoppingChecksCompanion(
      server: Value(server),
      entryId: Value(entryId),
      checked: Value(checked),
      at: Value(at),
    );
  }

  factory PendingShoppingCheckRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingShoppingCheckRow(
      server: serializer.fromJson<String>(json['server']),
      entryId: serializer.fromJson<int>(json['entryId']),
      checked: serializer.fromJson<bool>(json['checked']),
      at: serializer.fromJson<int>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'server': serializer.toJson<String>(server),
      'entryId': serializer.toJson<int>(entryId),
      'checked': serializer.toJson<bool>(checked),
      'at': serializer.toJson<int>(at),
    };
  }

  PendingShoppingCheckRow copyWith({
    String? server,
    int? entryId,
    bool? checked,
    int? at,
  }) => PendingShoppingCheckRow(
    server: server ?? this.server,
    entryId: entryId ?? this.entryId,
    checked: checked ?? this.checked,
    at: at ?? this.at,
  );
  PendingShoppingCheckRow copyWithCompanion(
    PendingShoppingChecksCompanion data,
  ) {
    return PendingShoppingCheckRow(
      server: data.server.present ? data.server.value : this.server,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      checked: data.checked.present ? data.checked.value : this.checked,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingShoppingCheckRow(')
          ..write('server: $server, ')
          ..write('entryId: $entryId, ')
          ..write('checked: $checked, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(server, entryId, checked, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingShoppingCheckRow &&
          other.server == this.server &&
          other.entryId == this.entryId &&
          other.checked == this.checked &&
          other.at == this.at);
}

class PendingShoppingChecksCompanion
    extends UpdateCompanion<PendingShoppingCheckRow> {
  final Value<String> server;
  final Value<int> entryId;
  final Value<bool> checked;
  final Value<int> at;
  final Value<int> rowid;
  const PendingShoppingChecksCompanion({
    this.server = const Value.absent(),
    this.entryId = const Value.absent(),
    this.checked = const Value.absent(),
    this.at = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingShoppingChecksCompanion.insert({
    required String server,
    required int entryId,
    required bool checked,
    required int at,
    this.rowid = const Value.absent(),
  }) : server = Value(server),
       entryId = Value(entryId),
       checked = Value(checked),
       at = Value(at);
  static Insertable<PendingShoppingCheckRow> custom({
    Expression<String>? server,
    Expression<int>? entryId,
    Expression<bool>? checked,
    Expression<int>? at,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (server != null) 'server': server,
      if (entryId != null) 'entry_id': entryId,
      if (checked != null) 'checked': checked,
      if (at != null) 'at': at,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingShoppingChecksCompanion copyWith({
    Value<String>? server,
    Value<int>? entryId,
    Value<bool>? checked,
    Value<int>? at,
    Value<int>? rowid,
  }) {
    return PendingShoppingChecksCompanion(
      server: server ?? this.server,
      entryId: entryId ?? this.entryId,
      checked: checked ?? this.checked,
      at: at ?? this.at,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (server.present) {
      map['server'] = Variable<String>(server.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (checked.present) {
      map['checked'] = Variable<bool>(checked.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingShoppingChecksCompanion(')
          ..write('server: $server, ')
          ..write('entryId: $entryId, ')
          ..write('checked: $checked, ')
          ..write('at: $at, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingShoppingItemRowsTable extends PendingShoppingItemRows
    with TableInfo<$PendingShoppingItemRowsTable, PendingShoppingItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingShoppingItemRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _serverMeta = const VerificationMeta('server');
  @override
  late final GeneratedColumn<String> server = GeneratedColumn<String>(
    'server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [server, itemId, at, json];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_shopping_item';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingShoppingItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('server')) {
      context.handle(
        _serverMeta,
        server.isAcceptableOrUnknown(data['server']!, _serverMeta),
      );
    } else if (isInserting) {
      context.missing(_serverMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {server, itemId};
  @override
  PendingShoppingItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingShoppingItemRow(
      server: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
    );
  }

  @override
  $PendingShoppingItemRowsTable createAlias(String alias) {
    return $PendingShoppingItemRowsTable(attachedDatabase, alias);
  }
}

class PendingShoppingItemRow extends DataClass
    implements Insertable<PendingShoppingItemRow> {
  /// The server it is for, as `TandoorConnection.serverUrl`.
  final String server;

  /// The `PendingShoppingItem.id`.
  final String itemId;

  /// When it was added, in microseconds since the epoch.
  final int at;

  /// The `PendingShoppingItem` as JSON.
  final String json;
  const PendingShoppingItemRow({
    required this.server,
    required this.itemId,
    required this.at,
    required this.json,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['server'] = Variable<String>(server);
    map['item_id'] = Variable<String>(itemId);
    map['at'] = Variable<int>(at);
    map['json'] = Variable<String>(json);
    return map;
  }

  PendingShoppingItemRowsCompanion toCompanion(bool nullToAbsent) {
    return PendingShoppingItemRowsCompanion(
      server: Value(server),
      itemId: Value(itemId),
      at: Value(at),
      json: Value(json),
    );
  }

  factory PendingShoppingItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingShoppingItemRow(
      server: serializer.fromJson<String>(json['server']),
      itemId: serializer.fromJson<String>(json['itemId']),
      at: serializer.fromJson<int>(json['at']),
      json: serializer.fromJson<String>(json['json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'server': serializer.toJson<String>(server),
      'itemId': serializer.toJson<String>(itemId),
      'at': serializer.toJson<int>(at),
      'json': serializer.toJson<String>(json),
    };
  }

  PendingShoppingItemRow copyWith({
    String? server,
    String? itemId,
    int? at,
    String? json,
  }) => PendingShoppingItemRow(
    server: server ?? this.server,
    itemId: itemId ?? this.itemId,
    at: at ?? this.at,
    json: json ?? this.json,
  );
  PendingShoppingItemRow copyWithCompanion(
    PendingShoppingItemRowsCompanion data,
  ) {
    return PendingShoppingItemRow(
      server: data.server.present ? data.server.value : this.server,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      at: data.at.present ? data.at.value : this.at,
      json: data.json.present ? data.json.value : this.json,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingShoppingItemRow(')
          ..write('server: $server, ')
          ..write('itemId: $itemId, ')
          ..write('at: $at, ')
          ..write('json: $json')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(server, itemId, at, json);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingShoppingItemRow &&
          other.server == this.server &&
          other.itemId == this.itemId &&
          other.at == this.at &&
          other.json == this.json);
}

class PendingShoppingItemRowsCompanion
    extends UpdateCompanion<PendingShoppingItemRow> {
  final Value<String> server;
  final Value<String> itemId;
  final Value<int> at;
  final Value<String> json;
  final Value<int> rowid;
  const PendingShoppingItemRowsCompanion({
    this.server = const Value.absent(),
    this.itemId = const Value.absent(),
    this.at = const Value.absent(),
    this.json = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingShoppingItemRowsCompanion.insert({
    required String server,
    required String itemId,
    required int at,
    required String json,
    this.rowid = const Value.absent(),
  }) : server = Value(server),
       itemId = Value(itemId),
       at = Value(at),
       json = Value(json);
  static Insertable<PendingShoppingItemRow> custom({
    Expression<String>? server,
    Expression<String>? itemId,
    Expression<int>? at,
    Expression<String>? json,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (server != null) 'server': server,
      if (itemId != null) 'item_id': itemId,
      if (at != null) 'at': at,
      if (json != null) 'json': json,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingShoppingItemRowsCompanion copyWith({
    Value<String>? server,
    Value<String>? itemId,
    Value<int>? at,
    Value<String>? json,
    Value<int>? rowid,
  }) {
    return PendingShoppingItemRowsCompanion(
      server: server ?? this.server,
      itemId: itemId ?? this.itemId,
      at: at ?? this.at,
      json: json ?? this.json,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (server.present) {
      map['server'] = Variable<String>(server.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingShoppingItemRowsCompanion(')
          ..write('server: $server, ')
          ..write('itemId: $itemId, ')
          ..write('at: $at, ')
          ..write('json: $json, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$CacheDatabase extends GeneratedDatabase {
  _$CacheDatabase(QueryExecutor e) : super(e);
  $CacheDatabaseManager get managers => $CacheDatabaseManager(this);
  late final $CachedRecipesTable cachedRecipes = $CachedRecipesTable(this);
  late final $CachedImagesTable cachedImages = $CachedImagesTable(this);
  late final $CachedSavedFiltersTable cachedSavedFilters =
      $CachedSavedFiltersTable(this);
  late final $CachedMealPlansTable cachedMealPlans = $CachedMealPlansTable(
    this,
  );
  late final $CachedShoppingEntriesTable cachedShoppingEntries =
      $CachedShoppingEntriesTable(this);
  late final $CachedBooksTable cachedBooks = $CachedBooksTable(this);
  late final $CachedBookPagesTable cachedBookPages = $CachedBookPagesTable(
    this,
  );
  late final $CachedCookHistoriesTable cachedCookHistories =
      $CachedCookHistoriesTable(this);
  late final $CachedValuesTable cachedValues = $CachedValuesTable(this);
  late final $EditorDraftsTable editorDrafts = $EditorDraftsTable(this);
  late final $EditorDraftPicturesTable editorDraftPictures =
      $EditorDraftPicturesTable(this);
  late final $PendingShoppingChecksTable pendingShoppingChecks =
      $PendingShoppingChecksTable(this);
  late final $PendingShoppingItemRowsTable pendingShoppingItemRows =
      $PendingShoppingItemRowsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedRecipes,
    cachedImages,
    cachedSavedFilters,
    cachedMealPlans,
    cachedShoppingEntries,
    cachedBooks,
    cachedBookPages,
    cachedCookHistories,
    cachedValues,
    editorDrafts,
    editorDraftPictures,
    pendingShoppingChecks,
    pendingShoppingItemRows,
  ];
}

typedef $$CachedRecipesTableCreateCompanionBuilder =
    CachedRecipesCompanion Function({
      Value<int> id,
      required String name,
      Value<String?> imageUrl,
      Value<DateTime?> updatedAt,
      required String json,
      required int lastOpenedAt,
    });
typedef $$CachedRecipesTableUpdateCompanionBuilder =
    CachedRecipesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String?> imageUrl,
      Value<DateTime?> updatedAt,
      Value<String> json,
      Value<int> lastOpenedAt,
    });

class $$CachedRecipesTableFilterComposer
    extends Composer<_$CacheDatabase, $CachedRecipesTable> {
  $$CachedRecipesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedRecipesTableOrderingComposer
    extends Composer<_$CacheDatabase, $CachedRecipesTable> {
  $$CachedRecipesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedRecipesTableAnnotationComposer
    extends Composer<_$CacheDatabase, $CachedRecipesTable> {
  $$CachedRecipesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<int> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => column,
  );
}

class $$CachedRecipesTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $CachedRecipesTable,
          CachedRecipeRow,
          $$CachedRecipesTableFilterComposer,
          $$CachedRecipesTableOrderingComposer,
          $$CachedRecipesTableAnnotationComposer,
          $$CachedRecipesTableCreateCompanionBuilder,
          $$CachedRecipesTableUpdateCompanionBuilder,
          (
            CachedRecipeRow,
            BaseReferences<
              _$CacheDatabase,
              $CachedRecipesTable,
              CachedRecipeRow
            >,
          ),
          CachedRecipeRow,
          PrefetchHooks Function()
        > {
  $$CachedRecipesTableTableManager(
    _$CacheDatabase db,
    $CachedRecipesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedRecipesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedRecipesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedRecipesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<int> lastOpenedAt = const Value.absent(),
              }) => CachedRecipesCompanion(
                id: id,
                name: name,
                imageUrl: imageUrl,
                updatedAt: updatedAt,
                json: json,
                lastOpenedAt: lastOpenedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> imageUrl = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                required String json,
                required int lastOpenedAt,
              }) => CachedRecipesCompanion.insert(
                id: id,
                name: name,
                imageUrl: imageUrl,
                updatedAt: updatedAt,
                json: json,
                lastOpenedAt: lastOpenedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedRecipesTable, CachedRecipeRow>(table),
                  BaseReferences<
                    _$CacheDatabase,
                    $CachedRecipesTable,
                    CachedRecipeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedRecipesTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $CachedRecipesTable,
      CachedRecipeRow,
      $$CachedRecipesTableFilterComposer,
      $$CachedRecipesTableOrderingComposer,
      $$CachedRecipesTableAnnotationComposer,
      $$CachedRecipesTableCreateCompanionBuilder,
      $$CachedRecipesTableUpdateCompanionBuilder,
      (
        CachedRecipeRow,
        BaseReferences<_$CacheDatabase, $CachedRecipesTable, CachedRecipeRow>,
      ),
      CachedRecipeRow,
      PrefetchHooks Function()
    >;
typedef $$CachedImagesTableCreateCompanionBuilder =
    CachedImagesCompanion Function({
      required String url,
      required Uint8List bytes,
      Value<int> rowid,
    });
typedef $$CachedImagesTableUpdateCompanionBuilder =
    CachedImagesCompanion Function({
      Value<String> url,
      Value<Uint8List> bytes,
      Value<int> rowid,
    });

class $$CachedImagesTableFilterComposer
    extends Composer<_$CacheDatabase, $CachedImagesTable> {
  $$CachedImagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedImagesTableOrderingComposer
    extends Composer<_$CacheDatabase, $CachedImagesTable> {
  $$CachedImagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedImagesTableAnnotationComposer
    extends Composer<_$CacheDatabase, $CachedImagesTable> {
  $$CachedImagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);
}

class $$CachedImagesTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $CachedImagesTable,
          CachedImageRow,
          $$CachedImagesTableFilterComposer,
          $$CachedImagesTableOrderingComposer,
          $$CachedImagesTableAnnotationComposer,
          $$CachedImagesTableCreateCompanionBuilder,
          $$CachedImagesTableUpdateCompanionBuilder,
          (
            CachedImageRow,
            BaseReferences<_$CacheDatabase, $CachedImagesTable, CachedImageRow>,
          ),
          CachedImageRow,
          PrefetchHooks Function()
        > {
  $$CachedImagesTableTableManager(_$CacheDatabase db, $CachedImagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedImagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedImagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedImagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> url = const Value.absent(),
            Value<Uint8List> bytes = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => CachedImagesCompanion(url: url, bytes: bytes, rowid: rowid),
          createCompanionCallback:
              ({
                required String url,
                required Uint8List bytes,
                Value<int> rowid = const Value.absent(),
              }) => CachedImagesCompanion.insert(
                url: url,
                bytes: bytes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedImagesTable, CachedImageRow>(table),
                  BaseReferences<
                    _$CacheDatabase,
                    $CachedImagesTable,
                    CachedImageRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedImagesTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $CachedImagesTable,
      CachedImageRow,
      $$CachedImagesTableFilterComposer,
      $$CachedImagesTableOrderingComposer,
      $$CachedImagesTableAnnotationComposer,
      $$CachedImagesTableCreateCompanionBuilder,
      $$CachedImagesTableUpdateCompanionBuilder,
      (
        CachedImageRow,
        BaseReferences<_$CacheDatabase, $CachedImagesTable, CachedImageRow>,
      ),
      CachedImageRow,
      PrefetchHooks Function()
    >;
typedef $$CachedSavedFiltersTableCreateCompanionBuilder =
    CachedSavedFiltersCompanion Function({
      Value<int> id,
      required String name,
      Value<String?> search,
      required bool own,
      required int position,
    });
typedef $$CachedSavedFiltersTableUpdateCompanionBuilder =
    CachedSavedFiltersCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String?> search,
      Value<bool> own,
      Value<int> position,
    });

class $$CachedSavedFiltersTableFilterComposer
    extends Composer<_$CacheDatabase, $CachedSavedFiltersTable> {
  $$CachedSavedFiltersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get search => $composableBuilder(
    column: $table.search,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get own => $composableBuilder(
    column: $table.own,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedSavedFiltersTableOrderingComposer
    extends Composer<_$CacheDatabase, $CachedSavedFiltersTable> {
  $$CachedSavedFiltersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get search => $composableBuilder(
    column: $table.search,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get own => $composableBuilder(
    column: $table.own,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedSavedFiltersTableAnnotationComposer
    extends Composer<_$CacheDatabase, $CachedSavedFiltersTable> {
  $$CachedSavedFiltersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get search =>
      $composableBuilder(column: $table.search, builder: (column) => column);

  GeneratedColumn<bool> get own =>
      $composableBuilder(column: $table.own, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$CachedSavedFiltersTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $CachedSavedFiltersTable,
          CachedSavedFilterRow,
          $$CachedSavedFiltersTableFilterComposer,
          $$CachedSavedFiltersTableOrderingComposer,
          $$CachedSavedFiltersTableAnnotationComposer,
          $$CachedSavedFiltersTableCreateCompanionBuilder,
          $$CachedSavedFiltersTableUpdateCompanionBuilder,
          (
            CachedSavedFilterRow,
            BaseReferences<
              _$CacheDatabase,
              $CachedSavedFiltersTable,
              CachedSavedFilterRow
            >,
          ),
          CachedSavedFilterRow,
          PrefetchHooks Function()
        > {
  $$CachedSavedFiltersTableTableManager(
    _$CacheDatabase db,
    $CachedSavedFiltersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedSavedFiltersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedSavedFiltersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedSavedFiltersTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> search = const Value.absent(),
                Value<bool> own = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => CachedSavedFiltersCompanion(
                id: id,
                name: name,
                search: search,
                own: own,
                position: position,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> search = const Value.absent(),
                required bool own,
                required int position,
              }) => CachedSavedFiltersCompanion.insert(
                id: id,
                name: name,
                search: search,
                own: own,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedSavedFiltersTable, CachedSavedFilterRow>(
                    table,
                  ),
                  BaseReferences<
                    _$CacheDatabase,
                    $CachedSavedFiltersTable,
                    CachedSavedFilterRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedSavedFiltersTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $CachedSavedFiltersTable,
      CachedSavedFilterRow,
      $$CachedSavedFiltersTableFilterComposer,
      $$CachedSavedFiltersTableOrderingComposer,
      $$CachedSavedFiltersTableAnnotationComposer,
      $$CachedSavedFiltersTableCreateCompanionBuilder,
      $$CachedSavedFiltersTableUpdateCompanionBuilder,
      (
        CachedSavedFilterRow,
        BaseReferences<
          _$CacheDatabase,
          $CachedSavedFiltersTable,
          CachedSavedFilterRow
        >,
      ),
      CachedSavedFilterRow,
      PrefetchHooks Function()
    >;
typedef $$CachedMealPlansTableCreateCompanionBuilder =
    CachedMealPlansCompanion Function({
      required String fromDay,
      required String toDay,
      required String json,
      required int storedAt,
      Value<int> rowid,
    });
typedef $$CachedMealPlansTableUpdateCompanionBuilder =
    CachedMealPlansCompanion Function({
      Value<String> fromDay,
      Value<String> toDay,
      Value<String> json,
      Value<int> storedAt,
      Value<int> rowid,
    });

class $$CachedMealPlansTableFilterComposer
    extends Composer<_$CacheDatabase, $CachedMealPlansTable> {
  $$CachedMealPlansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fromDay => $composableBuilder(
    column: $table.fromDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toDay => $composableBuilder(
    column: $table.toDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get storedAt => $composableBuilder(
    column: $table.storedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedMealPlansTableOrderingComposer
    extends Composer<_$CacheDatabase, $CachedMealPlansTable> {
  $$CachedMealPlansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fromDay => $composableBuilder(
    column: $table.fromDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toDay => $composableBuilder(
    column: $table.toDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get storedAt => $composableBuilder(
    column: $table.storedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedMealPlansTableAnnotationComposer
    extends Composer<_$CacheDatabase, $CachedMealPlansTable> {
  $$CachedMealPlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fromDay =>
      $composableBuilder(column: $table.fromDay, builder: (column) => column);

  GeneratedColumn<String> get toDay =>
      $composableBuilder(column: $table.toDay, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<int> get storedAt =>
      $composableBuilder(column: $table.storedAt, builder: (column) => column);
}

class $$CachedMealPlansTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $CachedMealPlansTable,
          CachedMealPlansRow,
          $$CachedMealPlansTableFilterComposer,
          $$CachedMealPlansTableOrderingComposer,
          $$CachedMealPlansTableAnnotationComposer,
          $$CachedMealPlansTableCreateCompanionBuilder,
          $$CachedMealPlansTableUpdateCompanionBuilder,
          (
            CachedMealPlansRow,
            BaseReferences<
              _$CacheDatabase,
              $CachedMealPlansTable,
              CachedMealPlansRow
            >,
          ),
          CachedMealPlansRow,
          PrefetchHooks Function()
        > {
  $$CachedMealPlansTableTableManager(
    _$CacheDatabase db,
    $CachedMealPlansTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedMealPlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedMealPlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedMealPlansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fromDay = const Value.absent(),
                Value<String> toDay = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<int> storedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedMealPlansCompanion(
                fromDay: fromDay,
                toDay: toDay,
                json: json,
                storedAt: storedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fromDay,
                required String toDay,
                required String json,
                required int storedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedMealPlansCompanion.insert(
                fromDay: fromDay,
                toDay: toDay,
                json: json,
                storedAt: storedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedMealPlansTable, CachedMealPlansRow>(table),
                  BaseReferences<
                    _$CacheDatabase,
                    $CachedMealPlansTable,
                    CachedMealPlansRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedMealPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $CachedMealPlansTable,
      CachedMealPlansRow,
      $$CachedMealPlansTableFilterComposer,
      $$CachedMealPlansTableOrderingComposer,
      $$CachedMealPlansTableAnnotationComposer,
      $$CachedMealPlansTableCreateCompanionBuilder,
      $$CachedMealPlansTableUpdateCompanionBuilder,
      (
        CachedMealPlansRow,
        BaseReferences<
          _$CacheDatabase,
          $CachedMealPlansTable,
          CachedMealPlansRow
        >,
      ),
      CachedMealPlansRow,
      PrefetchHooks Function()
    >;
typedef $$CachedShoppingEntriesTableCreateCompanionBuilder =
    CachedShoppingEntriesCompanion Function({
      Value<int> id,
      required int position,
      required String json,
    });
typedef $$CachedShoppingEntriesTableUpdateCompanionBuilder =
    CachedShoppingEntriesCompanion Function({
      Value<int> id,
      Value<int> position,
      Value<String> json,
    });

class $$CachedShoppingEntriesTableFilterComposer
    extends Composer<_$CacheDatabase, $CachedShoppingEntriesTable> {
  $$CachedShoppingEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedShoppingEntriesTableOrderingComposer
    extends Composer<_$CacheDatabase, $CachedShoppingEntriesTable> {
  $$CachedShoppingEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedShoppingEntriesTableAnnotationComposer
    extends Composer<_$CacheDatabase, $CachedShoppingEntriesTable> {
  $$CachedShoppingEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);
}

class $$CachedShoppingEntriesTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $CachedShoppingEntriesTable,
          CachedShoppingEntryRow,
          $$CachedShoppingEntriesTableFilterComposer,
          $$CachedShoppingEntriesTableOrderingComposer,
          $$CachedShoppingEntriesTableAnnotationComposer,
          $$CachedShoppingEntriesTableCreateCompanionBuilder,
          $$CachedShoppingEntriesTableUpdateCompanionBuilder,
          (
            CachedShoppingEntryRow,
            BaseReferences<
              _$CacheDatabase,
              $CachedShoppingEntriesTable,
              CachedShoppingEntryRow
            >,
          ),
          CachedShoppingEntryRow,
          PrefetchHooks Function()
        > {
  $$CachedShoppingEntriesTableTableManager(
    _$CacheDatabase db,
    $CachedShoppingEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedShoppingEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedShoppingEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedShoppingEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> json = const Value.absent(),
              }) => CachedShoppingEntriesCompanion(
                id: id,
                position: position,
                json: json,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int position,
                required String json,
              }) => CachedShoppingEntriesCompanion.insert(
                id: id,
                position: position,
                json: json,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedShoppingEntriesTable,
                    CachedShoppingEntryRow
                  >(table),
                  BaseReferences<
                    _$CacheDatabase,
                    $CachedShoppingEntriesTable,
                    CachedShoppingEntryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedShoppingEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $CachedShoppingEntriesTable,
      CachedShoppingEntryRow,
      $$CachedShoppingEntriesTableFilterComposer,
      $$CachedShoppingEntriesTableOrderingComposer,
      $$CachedShoppingEntriesTableAnnotationComposer,
      $$CachedShoppingEntriesTableCreateCompanionBuilder,
      $$CachedShoppingEntriesTableUpdateCompanionBuilder,
      (
        CachedShoppingEntryRow,
        BaseReferences<
          _$CacheDatabase,
          $CachedShoppingEntriesTable,
          CachedShoppingEntryRow
        >,
      ),
      CachedShoppingEntryRow,
      PrefetchHooks Function()
    >;
typedef $$CachedBooksTableCreateCompanionBuilder =
    CachedBooksCompanion Function({
      Value<int> id,
      required int position,
      required String json,
      Value<int?> recipeCount,
      Value<int?> recipeCountAt,
    });
typedef $$CachedBooksTableUpdateCompanionBuilder =
    CachedBooksCompanion Function({
      Value<int> id,
      Value<int> position,
      Value<String> json,
      Value<int?> recipeCount,
      Value<int?> recipeCountAt,
    });

class $$CachedBooksTableFilterComposer
    extends Composer<_$CacheDatabase, $CachedBooksTable> {
  $$CachedBooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recipeCount => $composableBuilder(
    column: $table.recipeCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recipeCountAt => $composableBuilder(
    column: $table.recipeCountAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedBooksTableOrderingComposer
    extends Composer<_$CacheDatabase, $CachedBooksTable> {
  $$CachedBooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recipeCount => $composableBuilder(
    column: $table.recipeCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recipeCountAt => $composableBuilder(
    column: $table.recipeCountAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedBooksTableAnnotationComposer
    extends Composer<_$CacheDatabase, $CachedBooksTable> {
  $$CachedBooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<int> get recipeCount => $composableBuilder(
    column: $table.recipeCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recipeCountAt => $composableBuilder(
    column: $table.recipeCountAt,
    builder: (column) => column,
  );
}

class $$CachedBooksTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $CachedBooksTable,
          CachedBookRow,
          $$CachedBooksTableFilterComposer,
          $$CachedBooksTableOrderingComposer,
          $$CachedBooksTableAnnotationComposer,
          $$CachedBooksTableCreateCompanionBuilder,
          $$CachedBooksTableUpdateCompanionBuilder,
          (
            CachedBookRow,
            BaseReferences<_$CacheDatabase, $CachedBooksTable, CachedBookRow>,
          ),
          CachedBookRow,
          PrefetchHooks Function()
        > {
  $$CachedBooksTableTableManager(_$CacheDatabase db, $CachedBooksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedBooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedBooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedBooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<int?> recipeCount = const Value.absent(),
                Value<int?> recipeCountAt = const Value.absent(),
              }) => CachedBooksCompanion(
                id: id,
                position: position,
                json: json,
                recipeCount: recipeCount,
                recipeCountAt: recipeCountAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int position,
                required String json,
                Value<int?> recipeCount = const Value.absent(),
                Value<int?> recipeCountAt = const Value.absent(),
              }) => CachedBooksCompanion.insert(
                id: id,
                position: position,
                json: json,
                recipeCount: recipeCount,
                recipeCountAt: recipeCountAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedBooksTable, CachedBookRow>(table),
                  BaseReferences<
                    _$CacheDatabase,
                    $CachedBooksTable,
                    CachedBookRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedBooksTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $CachedBooksTable,
      CachedBookRow,
      $$CachedBooksTableFilterComposer,
      $$CachedBooksTableOrderingComposer,
      $$CachedBooksTableAnnotationComposer,
      $$CachedBooksTableCreateCompanionBuilder,
      $$CachedBooksTableUpdateCompanionBuilder,
      (
        CachedBookRow,
        BaseReferences<_$CacheDatabase, $CachedBooksTable, CachedBookRow>,
      ),
      CachedBookRow,
      PrefetchHooks Function()
    >;
typedef $$CachedBookPagesTableCreateCompanionBuilder =
    CachedBookPagesCompanion Function({
      required int bookId,
      required String kind,
      required int page,
      required int pageSize,
      required String json,
      required int totalCount,
      required bool hasMore,
      required int storedAt,
      Value<int> rowid,
    });
typedef $$CachedBookPagesTableUpdateCompanionBuilder =
    CachedBookPagesCompanion Function({
      Value<int> bookId,
      Value<String> kind,
      Value<int> page,
      Value<int> pageSize,
      Value<String> json,
      Value<int> totalCount,
      Value<bool> hasMore,
      Value<int> storedAt,
      Value<int> rowid,
    });

class $$CachedBookPagesTableFilterComposer
    extends Composer<_$CacheDatabase, $CachedBookPagesTable> {
  $$CachedBookPagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageSize => $composableBuilder(
    column: $table.pageSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasMore => $composableBuilder(
    column: $table.hasMore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get storedAt => $composableBuilder(
    column: $table.storedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedBookPagesTableOrderingComposer
    extends Composer<_$CacheDatabase, $CachedBookPagesTable> {
  $$CachedBookPagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageSize => $composableBuilder(
    column: $table.pageSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasMore => $composableBuilder(
    column: $table.hasMore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get storedAt => $composableBuilder(
    column: $table.storedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedBookPagesTableAnnotationComposer
    extends Composer<_$CacheDatabase, $CachedBookPagesTable> {
  $$CachedBookPagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => column);

  GeneratedColumn<int> get pageSize =>
      $composableBuilder(column: $table.pageSize, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasMore =>
      $composableBuilder(column: $table.hasMore, builder: (column) => column);

  GeneratedColumn<int> get storedAt =>
      $composableBuilder(column: $table.storedAt, builder: (column) => column);
}

class $$CachedBookPagesTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $CachedBookPagesTable,
          CachedBookPageRow,
          $$CachedBookPagesTableFilterComposer,
          $$CachedBookPagesTableOrderingComposer,
          $$CachedBookPagesTableAnnotationComposer,
          $$CachedBookPagesTableCreateCompanionBuilder,
          $$CachedBookPagesTableUpdateCompanionBuilder,
          (
            CachedBookPageRow,
            BaseReferences<
              _$CacheDatabase,
              $CachedBookPagesTable,
              CachedBookPageRow
            >,
          ),
          CachedBookPageRow,
          PrefetchHooks Function()
        > {
  $$CachedBookPagesTableTableManager(
    _$CacheDatabase db,
    $CachedBookPagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedBookPagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedBookPagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedBookPagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> bookId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> page = const Value.absent(),
                Value<int> pageSize = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<int> totalCount = const Value.absent(),
                Value<bool> hasMore = const Value.absent(),
                Value<int> storedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedBookPagesCompanion(
                bookId: bookId,
                kind: kind,
                page: page,
                pageSize: pageSize,
                json: json,
                totalCount: totalCount,
                hasMore: hasMore,
                storedAt: storedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int bookId,
                required String kind,
                required int page,
                required int pageSize,
                required String json,
                required int totalCount,
                required bool hasMore,
                required int storedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedBookPagesCompanion.insert(
                bookId: bookId,
                kind: kind,
                page: page,
                pageSize: pageSize,
                json: json,
                totalCount: totalCount,
                hasMore: hasMore,
                storedAt: storedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedBookPagesTable, CachedBookPageRow>(table),
                  BaseReferences<
                    _$CacheDatabase,
                    $CachedBookPagesTable,
                    CachedBookPageRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedBookPagesTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $CachedBookPagesTable,
      CachedBookPageRow,
      $$CachedBookPagesTableFilterComposer,
      $$CachedBookPagesTableOrderingComposer,
      $$CachedBookPagesTableAnnotationComposer,
      $$CachedBookPagesTableCreateCompanionBuilder,
      $$CachedBookPagesTableUpdateCompanionBuilder,
      (
        CachedBookPageRow,
        BaseReferences<
          _$CacheDatabase,
          $CachedBookPagesTable,
          CachedBookPageRow
        >,
      ),
      CachedBookPageRow,
      PrefetchHooks Function()
    >;
typedef $$CachedCookHistoriesTableCreateCompanionBuilder =
    CachedCookHistoriesCompanion Function({
      Value<int> recipeId,
      required String json,
      required int storedAt,
    });
typedef $$CachedCookHistoriesTableUpdateCompanionBuilder =
    CachedCookHistoriesCompanion Function({
      Value<int> recipeId,
      Value<String> json,
      Value<int> storedAt,
    });

class $$CachedCookHistoriesTableFilterComposer
    extends Composer<_$CacheDatabase, $CachedCookHistoriesTable> {
  $$CachedCookHistoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get recipeId => $composableBuilder(
    column: $table.recipeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get storedAt => $composableBuilder(
    column: $table.storedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedCookHistoriesTableOrderingComposer
    extends Composer<_$CacheDatabase, $CachedCookHistoriesTable> {
  $$CachedCookHistoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get recipeId => $composableBuilder(
    column: $table.recipeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get storedAt => $composableBuilder(
    column: $table.storedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedCookHistoriesTableAnnotationComposer
    extends Composer<_$CacheDatabase, $CachedCookHistoriesTable> {
  $$CachedCookHistoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get recipeId =>
      $composableBuilder(column: $table.recipeId, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<int> get storedAt =>
      $composableBuilder(column: $table.storedAt, builder: (column) => column);
}

class $$CachedCookHistoriesTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $CachedCookHistoriesTable,
          CachedCookHistoryRow,
          $$CachedCookHistoriesTableFilterComposer,
          $$CachedCookHistoriesTableOrderingComposer,
          $$CachedCookHistoriesTableAnnotationComposer,
          $$CachedCookHistoriesTableCreateCompanionBuilder,
          $$CachedCookHistoriesTableUpdateCompanionBuilder,
          (
            CachedCookHistoryRow,
            BaseReferences<
              _$CacheDatabase,
              $CachedCookHistoriesTable,
              CachedCookHistoryRow
            >,
          ),
          CachedCookHistoryRow,
          PrefetchHooks Function()
        > {
  $$CachedCookHistoriesTableTableManager(
    _$CacheDatabase db,
    $CachedCookHistoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedCookHistoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedCookHistoriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedCookHistoriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> recipeId = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<int> storedAt = const Value.absent(),
              }) => CachedCookHistoriesCompanion(
                recipeId: recipeId,
                json: json,
                storedAt: storedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> recipeId = const Value.absent(),
                required String json,
                required int storedAt,
              }) => CachedCookHistoriesCompanion.insert(
                recipeId: recipeId,
                json: json,
                storedAt: storedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedCookHistoriesTable, CachedCookHistoryRow>(
                    table,
                  ),
                  BaseReferences<
                    _$CacheDatabase,
                    $CachedCookHistoriesTable,
                    CachedCookHistoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedCookHistoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $CachedCookHistoriesTable,
      CachedCookHistoryRow,
      $$CachedCookHistoriesTableFilterComposer,
      $$CachedCookHistoriesTableOrderingComposer,
      $$CachedCookHistoriesTableAnnotationComposer,
      $$CachedCookHistoriesTableCreateCompanionBuilder,
      $$CachedCookHistoriesTableUpdateCompanionBuilder,
      (
        CachedCookHistoryRow,
        BaseReferences<
          _$CacheDatabase,
          $CachedCookHistoriesTable,
          CachedCookHistoryRow
        >,
      ),
      CachedCookHistoryRow,
      PrefetchHooks Function()
    >;
typedef $$CachedValuesTableCreateCompanionBuilder =
    CachedValuesCompanion Function({
      required String key,
      required String json,
      Value<int> rowid,
    });
typedef $$CachedValuesTableUpdateCompanionBuilder =
    CachedValuesCompanion Function({
      Value<String> key,
      Value<String> json,
      Value<int> rowid,
    });

class $$CachedValuesTableFilterComposer
    extends Composer<_$CacheDatabase, $CachedValuesTable> {
  $$CachedValuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedValuesTableOrderingComposer
    extends Composer<_$CacheDatabase, $CachedValuesTable> {
  $$CachedValuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedValuesTableAnnotationComposer
    extends Composer<_$CacheDatabase, $CachedValuesTable> {
  $$CachedValuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);
}

class $$CachedValuesTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $CachedValuesTable,
          CachedValueRow,
          $$CachedValuesTableFilterComposer,
          $$CachedValuesTableOrderingComposer,
          $$CachedValuesTableAnnotationComposer,
          $$CachedValuesTableCreateCompanionBuilder,
          $$CachedValuesTableUpdateCompanionBuilder,
          (
            CachedValueRow,
            BaseReferences<_$CacheDatabase, $CachedValuesTable, CachedValueRow>,
          ),
          CachedValueRow,
          PrefetchHooks Function()
        > {
  $$CachedValuesTableTableManager(_$CacheDatabase db, $CachedValuesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedValuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedValuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedValuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> json = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => CachedValuesCompanion(key: key, json: json, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String json,
                Value<int> rowid = const Value.absent(),
              }) => CachedValuesCompanion.insert(
                key: key,
                json: json,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedValuesTable, CachedValueRow>(table),
                  BaseReferences<
                    _$CacheDatabase,
                    $CachedValuesTable,
                    CachedValueRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedValuesTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $CachedValuesTable,
      CachedValueRow,
      $$CachedValuesTableFilterComposer,
      $$CachedValuesTableOrderingComposer,
      $$CachedValuesTableAnnotationComposer,
      $$CachedValuesTableCreateCompanionBuilder,
      $$CachedValuesTableUpdateCompanionBuilder,
      (
        CachedValueRow,
        BaseReferences<_$CacheDatabase, $CachedValuesTable, CachedValueRow>,
      ),
      CachedValueRow,
      PrefetchHooks Function()
    >;
typedef $$EditorDraftsTableCreateCompanionBuilder =
    EditorDraftsCompanion Function({
      Value<int> recipeId,
      required String json,
      required DateTime savedAt,
      Value<int?> baseUpdatedAt,
      Value<bool> hasPictures,
      Value<Uint8List?> imageBytes,
      Value<String?> imageFileName,
      Value<String?> imageMimeType,
      required bool removeImage,
    });
typedef $$EditorDraftsTableUpdateCompanionBuilder =
    EditorDraftsCompanion Function({
      Value<int> recipeId,
      Value<String> json,
      Value<DateTime> savedAt,
      Value<int?> baseUpdatedAt,
      Value<bool> hasPictures,
      Value<Uint8List?> imageBytes,
      Value<String?> imageFileName,
      Value<String?> imageMimeType,
      Value<bool> removeImage,
    });

class $$EditorDraftsTableFilterComposer
    extends Composer<_$CacheDatabase, $EditorDraftsTable> {
  $$EditorDraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get recipeId => $composableBuilder(
    column: $table.recipeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasPictures => $composableBuilder(
    column: $table.hasPictures,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get imageBytes => $composableBuilder(
    column: $table.imageBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageFileName => $composableBuilder(
    column: $table.imageFileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageMimeType => $composableBuilder(
    column: $table.imageMimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get removeImage => $composableBuilder(
    column: $table.removeImage,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EditorDraftsTableOrderingComposer
    extends Composer<_$CacheDatabase, $EditorDraftsTable> {
  $$EditorDraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get recipeId => $composableBuilder(
    column: $table.recipeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasPictures => $composableBuilder(
    column: $table.hasPictures,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get imageBytes => $composableBuilder(
    column: $table.imageBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageFileName => $composableBuilder(
    column: $table.imageFileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageMimeType => $composableBuilder(
    column: $table.imageMimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get removeImage => $composableBuilder(
    column: $table.removeImage,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EditorDraftsTableAnnotationComposer
    extends Composer<_$CacheDatabase, $EditorDraftsTable> {
  $$EditorDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get recipeId =>
      $composableBuilder(column: $table.recipeId, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<DateTime> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);

  GeneratedColumn<int> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasPictures => $composableBuilder(
    column: $table.hasPictures,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get imageBytes => $composableBuilder(
    column: $table.imageBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imageFileName => $composableBuilder(
    column: $table.imageFileName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imageMimeType => $composableBuilder(
    column: $table.imageMimeType,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get removeImage => $composableBuilder(
    column: $table.removeImage,
    builder: (column) => column,
  );
}

class $$EditorDraftsTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $EditorDraftsTable,
          EditorDraftRow,
          $$EditorDraftsTableFilterComposer,
          $$EditorDraftsTableOrderingComposer,
          $$EditorDraftsTableAnnotationComposer,
          $$EditorDraftsTableCreateCompanionBuilder,
          $$EditorDraftsTableUpdateCompanionBuilder,
          (
            EditorDraftRow,
            BaseReferences<_$CacheDatabase, $EditorDraftsTable, EditorDraftRow>,
          ),
          EditorDraftRow,
          PrefetchHooks Function()
        > {
  $$EditorDraftsTableTableManager(_$CacheDatabase db, $EditorDraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EditorDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EditorDraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EditorDraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> recipeId = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<DateTime> savedAt = const Value.absent(),
                Value<int?> baseUpdatedAt = const Value.absent(),
                Value<bool> hasPictures = const Value.absent(),
                Value<Uint8List?> imageBytes = const Value.absent(),
                Value<String?> imageFileName = const Value.absent(),
                Value<String?> imageMimeType = const Value.absent(),
                Value<bool> removeImage = const Value.absent(),
              }) => EditorDraftsCompanion(
                recipeId: recipeId,
                json: json,
                savedAt: savedAt,
                baseUpdatedAt: baseUpdatedAt,
                hasPictures: hasPictures,
                imageBytes: imageBytes,
                imageFileName: imageFileName,
                imageMimeType: imageMimeType,
                removeImage: removeImage,
              ),
          createCompanionCallback:
              ({
                Value<int> recipeId = const Value.absent(),
                required String json,
                required DateTime savedAt,
                Value<int?> baseUpdatedAt = const Value.absent(),
                Value<bool> hasPictures = const Value.absent(),
                Value<Uint8List?> imageBytes = const Value.absent(),
                Value<String?> imageFileName = const Value.absent(),
                Value<String?> imageMimeType = const Value.absent(),
                required bool removeImage,
              }) => EditorDraftsCompanion.insert(
                recipeId: recipeId,
                json: json,
                savedAt: savedAt,
                baseUpdatedAt: baseUpdatedAt,
                hasPictures: hasPictures,
                imageBytes: imageBytes,
                imageFileName: imageFileName,
                imageMimeType: imageMimeType,
                removeImage: removeImage,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EditorDraftsTable, EditorDraftRow>(table),
                  BaseReferences<
                    _$CacheDatabase,
                    $EditorDraftsTable,
                    EditorDraftRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EditorDraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $EditorDraftsTable,
      EditorDraftRow,
      $$EditorDraftsTableFilterComposer,
      $$EditorDraftsTableOrderingComposer,
      $$EditorDraftsTableAnnotationComposer,
      $$EditorDraftsTableCreateCompanionBuilder,
      $$EditorDraftsTableUpdateCompanionBuilder,
      (
        EditorDraftRow,
        BaseReferences<_$CacheDatabase, $EditorDraftsTable, EditorDraftRow>,
      ),
      EditorDraftRow,
      PrefetchHooks Function()
    >;
typedef $$EditorDraftPicturesTableCreateCompanionBuilder =
    EditorDraftPicturesCompanion Function({
      required int recipeId,
      required int position,
      required String json,
      Value<Uint8List?> upload,
      Value<Uint8List?> original,
      Value<int> rowid,
    });
typedef $$EditorDraftPicturesTableUpdateCompanionBuilder =
    EditorDraftPicturesCompanion Function({
      Value<int> recipeId,
      Value<int> position,
      Value<String> json,
      Value<Uint8List?> upload,
      Value<Uint8List?> original,
      Value<int> rowid,
    });

class $$EditorDraftPicturesTableFilterComposer
    extends Composer<_$CacheDatabase, $EditorDraftPicturesTable> {
  $$EditorDraftPicturesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get recipeId => $composableBuilder(
    column: $table.recipeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get upload => $composableBuilder(
    column: $table.upload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get original => $composableBuilder(
    column: $table.original,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EditorDraftPicturesTableOrderingComposer
    extends Composer<_$CacheDatabase, $EditorDraftPicturesTable> {
  $$EditorDraftPicturesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get recipeId => $composableBuilder(
    column: $table.recipeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get upload => $composableBuilder(
    column: $table.upload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get original => $composableBuilder(
    column: $table.original,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EditorDraftPicturesTableAnnotationComposer
    extends Composer<_$CacheDatabase, $EditorDraftPicturesTable> {
  $$EditorDraftPicturesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get recipeId =>
      $composableBuilder(column: $table.recipeId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<Uint8List> get upload =>
      $composableBuilder(column: $table.upload, builder: (column) => column);

  GeneratedColumn<Uint8List> get original =>
      $composableBuilder(column: $table.original, builder: (column) => column);
}

class $$EditorDraftPicturesTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $EditorDraftPicturesTable,
          EditorDraftPictureRow,
          $$EditorDraftPicturesTableFilterComposer,
          $$EditorDraftPicturesTableOrderingComposer,
          $$EditorDraftPicturesTableAnnotationComposer,
          $$EditorDraftPicturesTableCreateCompanionBuilder,
          $$EditorDraftPicturesTableUpdateCompanionBuilder,
          (
            EditorDraftPictureRow,
            BaseReferences<
              _$CacheDatabase,
              $EditorDraftPicturesTable,
              EditorDraftPictureRow
            >,
          ),
          EditorDraftPictureRow,
          PrefetchHooks Function()
        > {
  $$EditorDraftPicturesTableTableManager(
    _$CacheDatabase db,
    $EditorDraftPicturesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EditorDraftPicturesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EditorDraftPicturesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$EditorDraftPicturesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> recipeId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<Uint8List?> upload = const Value.absent(),
                Value<Uint8List?> original = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EditorDraftPicturesCompanion(
                recipeId: recipeId,
                position: position,
                json: json,
                upload: upload,
                original: original,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int recipeId,
                required int position,
                required String json,
                Value<Uint8List?> upload = const Value.absent(),
                Value<Uint8List?> original = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EditorDraftPicturesCompanion.insert(
                recipeId: recipeId,
                position: position,
                json: json,
                upload: upload,
                original: original,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EditorDraftPicturesTable, EditorDraftPictureRow>(
                    table,
                  ),
                  BaseReferences<
                    _$CacheDatabase,
                    $EditorDraftPicturesTable,
                    EditorDraftPictureRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EditorDraftPicturesTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $EditorDraftPicturesTable,
      EditorDraftPictureRow,
      $$EditorDraftPicturesTableFilterComposer,
      $$EditorDraftPicturesTableOrderingComposer,
      $$EditorDraftPicturesTableAnnotationComposer,
      $$EditorDraftPicturesTableCreateCompanionBuilder,
      $$EditorDraftPicturesTableUpdateCompanionBuilder,
      (
        EditorDraftPictureRow,
        BaseReferences<
          _$CacheDatabase,
          $EditorDraftPicturesTable,
          EditorDraftPictureRow
        >,
      ),
      EditorDraftPictureRow,
      PrefetchHooks Function()
    >;
typedef $$PendingShoppingChecksTableCreateCompanionBuilder =
    PendingShoppingChecksCompanion Function({
      required String server,
      required int entryId,
      required bool checked,
      required int at,
      Value<int> rowid,
    });
typedef $$PendingShoppingChecksTableUpdateCompanionBuilder =
    PendingShoppingChecksCompanion Function({
      Value<String> server,
      Value<int> entryId,
      Value<bool> checked,
      Value<int> at,
      Value<int> rowid,
    });

class $$PendingShoppingChecksTableFilterComposer
    extends Composer<_$CacheDatabase, $PendingShoppingChecksTable> {
  $$PendingShoppingChecksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get server => $composableBuilder(
    column: $table.server,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get checked => $composableBuilder(
    column: $table.checked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingShoppingChecksTableOrderingComposer
    extends Composer<_$CacheDatabase, $PendingShoppingChecksTable> {
  $$PendingShoppingChecksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get server => $composableBuilder(
    column: $table.server,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get checked => $composableBuilder(
    column: $table.checked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingShoppingChecksTableAnnotationComposer
    extends Composer<_$CacheDatabase, $PendingShoppingChecksTable> {
  $$PendingShoppingChecksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get server =>
      $composableBuilder(column: $table.server, builder: (column) => column);

  GeneratedColumn<int> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<bool> get checked =>
      $composableBuilder(column: $table.checked, builder: (column) => column);

  GeneratedColumn<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$PendingShoppingChecksTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $PendingShoppingChecksTable,
          PendingShoppingCheckRow,
          $$PendingShoppingChecksTableFilterComposer,
          $$PendingShoppingChecksTableOrderingComposer,
          $$PendingShoppingChecksTableAnnotationComposer,
          $$PendingShoppingChecksTableCreateCompanionBuilder,
          $$PendingShoppingChecksTableUpdateCompanionBuilder,
          (
            PendingShoppingCheckRow,
            BaseReferences<
              _$CacheDatabase,
              $PendingShoppingChecksTable,
              PendingShoppingCheckRow
            >,
          ),
          PendingShoppingCheckRow,
          PrefetchHooks Function()
        > {
  $$PendingShoppingChecksTableTableManager(
    _$CacheDatabase db,
    $PendingShoppingChecksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingShoppingChecksTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$PendingShoppingChecksTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PendingShoppingChecksTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> server = const Value.absent(),
                Value<int> entryId = const Value.absent(),
                Value<bool> checked = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingShoppingChecksCompanion(
                server: server,
                entryId: entryId,
                checked: checked,
                at: at,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String server,
                required int entryId,
                required bool checked,
                required int at,
                Value<int> rowid = const Value.absent(),
              }) => PendingShoppingChecksCompanion.insert(
                server: server,
                entryId: entryId,
                checked: checked,
                at: at,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $PendingShoppingChecksTable,
                    PendingShoppingCheckRow
                  >(table),
                  BaseReferences<
                    _$CacheDatabase,
                    $PendingShoppingChecksTable,
                    PendingShoppingCheckRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingShoppingChecksTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $PendingShoppingChecksTable,
      PendingShoppingCheckRow,
      $$PendingShoppingChecksTableFilterComposer,
      $$PendingShoppingChecksTableOrderingComposer,
      $$PendingShoppingChecksTableAnnotationComposer,
      $$PendingShoppingChecksTableCreateCompanionBuilder,
      $$PendingShoppingChecksTableUpdateCompanionBuilder,
      (
        PendingShoppingCheckRow,
        BaseReferences<
          _$CacheDatabase,
          $PendingShoppingChecksTable,
          PendingShoppingCheckRow
        >,
      ),
      PendingShoppingCheckRow,
      PrefetchHooks Function()
    >;
typedef $$PendingShoppingItemRowsTableCreateCompanionBuilder =
    PendingShoppingItemRowsCompanion Function({
      required String server,
      required String itemId,
      required int at,
      required String json,
      Value<int> rowid,
    });
typedef $$PendingShoppingItemRowsTableUpdateCompanionBuilder =
    PendingShoppingItemRowsCompanion Function({
      Value<String> server,
      Value<String> itemId,
      Value<int> at,
      Value<String> json,
      Value<int> rowid,
    });

class $$PendingShoppingItemRowsTableFilterComposer
    extends Composer<_$CacheDatabase, $PendingShoppingItemRowsTable> {
  $$PendingShoppingItemRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get server => $composableBuilder(
    column: $table.server,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingShoppingItemRowsTableOrderingComposer
    extends Composer<_$CacheDatabase, $PendingShoppingItemRowsTable> {
  $$PendingShoppingItemRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get server => $composableBuilder(
    column: $table.server,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingShoppingItemRowsTableAnnotationComposer
    extends Composer<_$CacheDatabase, $PendingShoppingItemRowsTable> {
  $$PendingShoppingItemRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get server =>
      $composableBuilder(column: $table.server, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);
}

class $$PendingShoppingItemRowsTableTableManager
    extends
        RootTableManager<
          _$CacheDatabase,
          $PendingShoppingItemRowsTable,
          PendingShoppingItemRow,
          $$PendingShoppingItemRowsTableFilterComposer,
          $$PendingShoppingItemRowsTableOrderingComposer,
          $$PendingShoppingItemRowsTableAnnotationComposer,
          $$PendingShoppingItemRowsTableCreateCompanionBuilder,
          $$PendingShoppingItemRowsTableUpdateCompanionBuilder,
          (
            PendingShoppingItemRow,
            BaseReferences<
              _$CacheDatabase,
              $PendingShoppingItemRowsTable,
              PendingShoppingItemRow
            >,
          ),
          PendingShoppingItemRow,
          PrefetchHooks Function()
        > {
  $$PendingShoppingItemRowsTableTableManager(
    _$CacheDatabase db,
    $PendingShoppingItemRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingShoppingItemRowsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$PendingShoppingItemRowsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PendingShoppingItemRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> server = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingShoppingItemRowsCompanion(
                server: server,
                itemId: itemId,
                at: at,
                json: json,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String server,
                required String itemId,
                required int at,
                required String json,
                Value<int> rowid = const Value.absent(),
              }) => PendingShoppingItemRowsCompanion.insert(
                server: server,
                itemId: itemId,
                at: at,
                json: json,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $PendingShoppingItemRowsTable,
                    PendingShoppingItemRow
                  >(table),
                  BaseReferences<
                    _$CacheDatabase,
                    $PendingShoppingItemRowsTable,
                    PendingShoppingItemRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingShoppingItemRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$CacheDatabase,
      $PendingShoppingItemRowsTable,
      PendingShoppingItemRow,
      $$PendingShoppingItemRowsTableFilterComposer,
      $$PendingShoppingItemRowsTableOrderingComposer,
      $$PendingShoppingItemRowsTableAnnotationComposer,
      $$PendingShoppingItemRowsTableCreateCompanionBuilder,
      $$PendingShoppingItemRowsTableUpdateCompanionBuilder,
      (
        PendingShoppingItemRow,
        BaseReferences<
          _$CacheDatabase,
          $PendingShoppingItemRowsTable,
          PendingShoppingItemRow
        >,
      ),
      PendingShoppingItemRow,
      PrefetchHooks Function()
    >;

class $CacheDatabaseManager {
  final _$CacheDatabase _db;
  $CacheDatabaseManager(this._db);
  $$CachedRecipesTableTableManager get cachedRecipes =>
      $$CachedRecipesTableTableManager(_db, _db.cachedRecipes);
  $$CachedImagesTableTableManager get cachedImages =>
      $$CachedImagesTableTableManager(_db, _db.cachedImages);
  $$CachedSavedFiltersTableTableManager get cachedSavedFilters =>
      $$CachedSavedFiltersTableTableManager(_db, _db.cachedSavedFilters);
  $$CachedMealPlansTableTableManager get cachedMealPlans =>
      $$CachedMealPlansTableTableManager(_db, _db.cachedMealPlans);
  $$CachedShoppingEntriesTableTableManager get cachedShoppingEntries =>
      $$CachedShoppingEntriesTableTableManager(_db, _db.cachedShoppingEntries);
  $$CachedBooksTableTableManager get cachedBooks =>
      $$CachedBooksTableTableManager(_db, _db.cachedBooks);
  $$CachedBookPagesTableTableManager get cachedBookPages =>
      $$CachedBookPagesTableTableManager(_db, _db.cachedBookPages);
  $$CachedCookHistoriesTableTableManager get cachedCookHistories =>
      $$CachedCookHistoriesTableTableManager(_db, _db.cachedCookHistories);
  $$CachedValuesTableTableManager get cachedValues =>
      $$CachedValuesTableTableManager(_db, _db.cachedValues);
  $$EditorDraftsTableTableManager get editorDrafts =>
      $$EditorDraftsTableTableManager(_db, _db.editorDrafts);
  $$EditorDraftPicturesTableTableManager get editorDraftPictures =>
      $$EditorDraftPicturesTableTableManager(_db, _db.editorDraftPictures);
  $$PendingShoppingChecksTableTableManager get pendingShoppingChecks =>
      $$PendingShoppingChecksTableTableManager(_db, _db.pendingShoppingChecks);
  $$PendingShoppingItemRowsTableTableManager get pendingShoppingItemRows =>
      $$PendingShoppingItemRowsTableTableManager(
        _db,
        _db.pendingShoppingItemRows,
      );
}
