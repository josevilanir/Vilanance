// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  @override
  late final GeneratedColumnWithTypeConverter<Institution, String> institution =
      GeneratedColumn<String>(
        'institution',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Institution>($AccountsTable.$converterinstitution);
  @override
  late final GeneratedColumnWithTypeConverter<AccountKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AccountKind>($AccountsTable.$converterkind);
  static const VerificationMeta _closingDayMeta = const VerificationMeta(
    'closingDay',
  );
  @override
  late final GeneratedColumn<int> closingDay = GeneratedColumn<int>(
    'closing_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  @override
  late final GeneratedColumn<int> dueDay = GeneratedColumn<int>(
    'due_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileAccountIdMeta = const VerificationMeta(
    'fileAccountId',
  );
  @override
  late final GeneratedColumn<String> fileAccountId = GeneratedColumn<String>(
    'file_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isSystemMeta = const VerificationMeta(
    'isSystem',
  );
  @override
  late final GeneratedColumn<bool> isSystem = GeneratedColumn<bool>(
    'is_system',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_system" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    institution,
    kind,
    closingDay,
    dueDay,
    fileAccountId,
    isSystem,
    archived,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('closing_day')) {
      context.handle(
        _closingDayMeta,
        closingDay.isAcceptableOrUnknown(data['closing_day']!, _closingDayMeta),
      );
    }
    if (data.containsKey('due_day')) {
      context.handle(
        _dueDayMeta,
        dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta),
      );
    }
    if (data.containsKey('file_account_id')) {
      context.handle(
        _fileAccountIdMeta,
        fileAccountId.isAcceptableOrUnknown(
          data['file_account_id']!,
          _fileAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('is_system')) {
      context.handle(
        _isSystemMeta,
        isSystem.isAcceptableOrUnknown(data['is_system']!, _isSystemMeta),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      institution: $AccountsTable.$converterinstitution.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}institution'],
        )!,
      ),
      kind: $AccountsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      closingDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}closing_day'],
      ),
      dueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_day'],
      ),
      fileAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_account_id'],
      ),
      isSystem: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_system'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Institution, String, String> $converterinstitution =
      const EnumNameConverter<Institution>(Institution.values);
  static JsonTypeConverter2<AccountKind, String, String> $converterkind =
      const EnumNameConverter<AccountKind>(AccountKind.values);
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String id;
  final String name;
  final Institution institution;
  final AccountKind kind;
  final int? closingDay;
  final int? dueDay;

  /// `ACCTID` do OFX, para reconhecer a conta no recebimento (R4.2).
  final String? fileAccountId;
  final bool isSystem;
  final bool archived;
  final DateTime createdAt;
  const AccountRow({
    required this.id,
    required this.name,
    required this.institution,
    required this.kind,
    this.closingDay,
    this.dueDay,
    this.fileAccountId,
    required this.isSystem,
    required this.archived,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['institution'] = Variable<String>(
        $AccountsTable.$converterinstitution.toSql(institution),
      );
    }
    {
      map['kind'] = Variable<String>($AccountsTable.$converterkind.toSql(kind));
    }
    if (!nullToAbsent || closingDay != null) {
      map['closing_day'] = Variable<int>(closingDay);
    }
    if (!nullToAbsent || dueDay != null) {
      map['due_day'] = Variable<int>(dueDay);
    }
    if (!nullToAbsent || fileAccountId != null) {
      map['file_account_id'] = Variable<String>(fileAccountId);
    }
    map['is_system'] = Variable<bool>(isSystem);
    map['archived'] = Variable<bool>(archived);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      institution: Value(institution),
      kind: Value(kind),
      closingDay: closingDay == null && nullToAbsent
          ? const Value.absent()
          : Value(closingDay),
      dueDay: dueDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDay),
      fileAccountId: fileAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(fileAccountId),
      isSystem: Value(isSystem),
      archived: Value(archived),
      createdAt: Value(createdAt),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      institution: $AccountsTable.$converterinstitution.fromJson(
        serializer.fromJson<String>(json['institution']),
      ),
      kind: $AccountsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      closingDay: serializer.fromJson<int?>(json['closingDay']),
      dueDay: serializer.fromJson<int?>(json['dueDay']),
      fileAccountId: serializer.fromJson<String?>(json['fileAccountId']),
      isSystem: serializer.fromJson<bool>(json['isSystem']),
      archived: serializer.fromJson<bool>(json['archived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'institution': serializer.toJson<String>(
        $AccountsTable.$converterinstitution.toJson(institution),
      ),
      'kind': serializer.toJson<String>(
        $AccountsTable.$converterkind.toJson(kind),
      ),
      'closingDay': serializer.toJson<int?>(closingDay),
      'dueDay': serializer.toJson<int?>(dueDay),
      'fileAccountId': serializer.toJson<String?>(fileAccountId),
      'isSystem': serializer.toJson<bool>(isSystem),
      'archived': serializer.toJson<bool>(archived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  AccountRow copyWith({
    String? id,
    String? name,
    Institution? institution,
    AccountKind? kind,
    Value<int?> closingDay = const Value.absent(),
    Value<int?> dueDay = const Value.absent(),
    Value<String?> fileAccountId = const Value.absent(),
    bool? isSystem,
    bool? archived,
    DateTime? createdAt,
  }) => AccountRow(
    id: id ?? this.id,
    name: name ?? this.name,
    institution: institution ?? this.institution,
    kind: kind ?? this.kind,
    closingDay: closingDay.present ? closingDay.value : this.closingDay,
    dueDay: dueDay.present ? dueDay.value : this.dueDay,
    fileAccountId: fileAccountId.present
        ? fileAccountId.value
        : this.fileAccountId,
    isSystem: isSystem ?? this.isSystem,
    archived: archived ?? this.archived,
    createdAt: createdAt ?? this.createdAt,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      institution: data.institution.present
          ? data.institution.value
          : this.institution,
      kind: data.kind.present ? data.kind.value : this.kind,
      closingDay: data.closingDay.present
          ? data.closingDay.value
          : this.closingDay,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      fileAccountId: data.fileAccountId.present
          ? data.fileAccountId.value
          : this.fileAccountId,
      isSystem: data.isSystem.present ? data.isSystem.value : this.isSystem,
      archived: data.archived.present ? data.archived.value : this.archived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('institution: $institution, ')
          ..write('kind: $kind, ')
          ..write('closingDay: $closingDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('fileAccountId: $fileAccountId, ')
          ..write('isSystem: $isSystem, ')
          ..write('archived: $archived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    institution,
    kind,
    closingDay,
    dueDay,
    fileAccountId,
    isSystem,
    archived,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.institution == this.institution &&
          other.kind == this.kind &&
          other.closingDay == this.closingDay &&
          other.dueDay == this.dueDay &&
          other.fileAccountId == this.fileAccountId &&
          other.isSystem == this.isSystem &&
          other.archived == this.archived &&
          other.createdAt == this.createdAt);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<Institution> institution;
  final Value<AccountKind> kind;
  final Value<int?> closingDay;
  final Value<int?> dueDay;
  final Value<String?> fileAccountId;
  final Value<bool> isSystem;
  final Value<bool> archived;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.institution = const Value.absent(),
    this.kind = const Value.absent(),
    this.closingDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.fileAccountId = const Value.absent(),
    this.isSystem = const Value.absent(),
    this.archived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String name,
    required Institution institution,
    required AccountKind kind,
    this.closingDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.fileAccountId = const Value.absent(),
    this.isSystem = const Value.absent(),
    this.archived = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       institution = Value(institution),
       kind = Value(kind),
       createdAt = Value(createdAt);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? institution,
    Expression<String>? kind,
    Expression<int>? closingDay,
    Expression<int>? dueDay,
    Expression<String>? fileAccountId,
    Expression<bool>? isSystem,
    Expression<bool>? archived,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (institution != null) 'institution': institution,
      if (kind != null) 'kind': kind,
      if (closingDay != null) 'closing_day': closingDay,
      if (dueDay != null) 'due_day': dueDay,
      if (fileAccountId != null) 'file_account_id': fileAccountId,
      if (isSystem != null) 'is_system': isSystem,
      if (archived != null) 'archived': archived,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<Institution>? institution,
    Value<AccountKind>? kind,
    Value<int?>? closingDay,
    Value<int?>? dueDay,
    Value<String?>? fileAccountId,
    Value<bool>? isSystem,
    Value<bool>? archived,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      institution: institution ?? this.institution,
      kind: kind ?? this.kind,
      closingDay: closingDay ?? this.closingDay,
      dueDay: dueDay ?? this.dueDay,
      fileAccountId: fileAccountId ?? this.fileAccountId,
      isSystem: isSystem ?? this.isSystem,
      archived: archived ?? this.archived,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (institution.present) {
      map['institution'] = Variable<String>(
        $AccountsTable.$converterinstitution.toSql(institution.value),
      );
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $AccountsTable.$converterkind.toSql(kind.value),
      );
    }
    if (closingDay.present) {
      map['closing_day'] = Variable<int>(closingDay.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<int>(dueDay.value);
    }
    if (fileAccountId.present) {
      map['file_account_id'] = Variable<String>(fileAccountId.value);
    }
    if (isSystem.present) {
      map['is_system'] = Variable<bool>(isSystem.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('institution: $institution, ')
          ..write('kind: $kind, ')
          ..write('closingDay: $closingDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('fileAccountId: $fileAccountId, ')
          ..write('isSystem: $isSystem, ')
          ..write('archived: $archived, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorHueMeta = const VerificationMeta(
    'colorHue',
  );
  @override
  late final GeneratedColumn<int> colorHue = GeneratedColumn<int>(
    'color_hue',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CategoryNature, String> nature =
      GeneratedColumn<String>(
        'nature',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CategoryNature>($CategoriesTable.$converternature);
  static const VerificationMeta _trackedMeta = const VerificationMeta(
    'tracked',
  );
  @override
  late final GeneratedColumn<bool> tracked = GeneratedColumn<bool>(
    'tracked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("tracked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SystemCategory?, String>
  systemKey = GeneratedColumn<String>(
    'system_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  ).withConverter<SystemCategory?>($CategoriesTable.$convertersystemKeyn);
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    colorHue,
    nature,
    tracked,
    systemKey,
    archived,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('color_hue')) {
      context.handle(
        _colorHueMeta,
        colorHue.isAcceptableOrUnknown(data['color_hue']!, _colorHueMeta),
      );
    }
    if (data.containsKey('tracked')) {
      context.handle(
        _trackedMeta,
        tracked.isAcceptableOrUnknown(data['tracked']!, _trackedMeta),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      colorHue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_hue'],
      ),
      nature: $CategoriesTable.$converternature.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}nature'],
        )!,
      ),
      tracked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}tracked'],
      )!,
      systemKey: $CategoriesTable.$convertersystemKeyn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}system_key'],
        ),
      ),
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CategoryNature, String, String> $converternature =
      const EnumNameConverter<CategoryNature>(CategoryNature.values);
  static JsonTypeConverter2<SystemCategory, String, String>
  $convertersystemKey = const EnumNameConverter<SystemCategory>(
    SystemCategory.values,
  );
  static JsonTypeConverter2<SystemCategory?, String?, String?>
  $convertersystemKeyn = JsonTypeConverter2.asNullable($convertersystemKey);
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String id;
  final String name;

  /// Nome do ícone Material (`restaurant`, `local_activity`…).
  final String icon;

  /// Matiz OKLCH da cor da categoria (protótipo); nula = cinza neutro.
  final int? colorHue;
  final CategoryNature nature;

  /// R3.1: aparece no "+ Lançar" e pode ter teto.
  final bool tracked;

  /// Chave da §6 para categorias de sistema; nula nas do usuário.
  final SystemCategory? systemKey;
  final bool archived;
  final DateTime createdAt;
  const CategoryRow({
    required this.id,
    required this.name,
    required this.icon,
    this.colorHue,
    required this.nature,
    required this.tracked,
    this.systemKey,
    required this.archived,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    if (!nullToAbsent || colorHue != null) {
      map['color_hue'] = Variable<int>(colorHue);
    }
    {
      map['nature'] = Variable<String>(
        $CategoriesTable.$converternature.toSql(nature),
      );
    }
    map['tracked'] = Variable<bool>(tracked);
    if (!nullToAbsent || systemKey != null) {
      map['system_key'] = Variable<String>(
        $CategoriesTable.$convertersystemKeyn.toSql(systemKey),
      );
    }
    map['archived'] = Variable<bool>(archived);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      colorHue: colorHue == null && nullToAbsent
          ? const Value.absent()
          : Value(colorHue),
      nature: Value(nature),
      tracked: Value(tracked),
      systemKey: systemKey == null && nullToAbsent
          ? const Value.absent()
          : Value(systemKey),
      archived: Value(archived),
      createdAt: Value(createdAt),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      colorHue: serializer.fromJson<int?>(json['colorHue']),
      nature: $CategoriesTable.$converternature.fromJson(
        serializer.fromJson<String>(json['nature']),
      ),
      tracked: serializer.fromJson<bool>(json['tracked']),
      systemKey: $CategoriesTable.$convertersystemKeyn.fromJson(
        serializer.fromJson<String?>(json['systemKey']),
      ),
      archived: serializer.fromJson<bool>(json['archived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'colorHue': serializer.toJson<int?>(colorHue),
      'nature': serializer.toJson<String>(
        $CategoriesTable.$converternature.toJson(nature),
      ),
      'tracked': serializer.toJson<bool>(tracked),
      'systemKey': serializer.toJson<String?>(
        $CategoriesTable.$convertersystemKeyn.toJson(systemKey),
      ),
      'archived': serializer.toJson<bool>(archived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CategoryRow copyWith({
    String? id,
    String? name,
    String? icon,
    Value<int?> colorHue = const Value.absent(),
    CategoryNature? nature,
    bool? tracked,
    Value<SystemCategory?> systemKey = const Value.absent(),
    bool? archived,
    DateTime? createdAt,
  }) => CategoryRow(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    colorHue: colorHue.present ? colorHue.value : this.colorHue,
    nature: nature ?? this.nature,
    tracked: tracked ?? this.tracked,
    systemKey: systemKey.present ? systemKey.value : this.systemKey,
    archived: archived ?? this.archived,
    createdAt: createdAt ?? this.createdAt,
  );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorHue: data.colorHue.present ? data.colorHue.value : this.colorHue,
      nature: data.nature.present ? data.nature.value : this.nature,
      tracked: data.tracked.present ? data.tracked.value : this.tracked,
      systemKey: data.systemKey.present ? data.systemKey.value : this.systemKey,
      archived: data.archived.present ? data.archived.value : this.archived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorHue: $colorHue, ')
          ..write('nature: $nature, ')
          ..write('tracked: $tracked, ')
          ..write('systemKey: $systemKey, ')
          ..write('archived: $archived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    icon,
    colorHue,
    nature,
    tracked,
    systemKey,
    archived,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.colorHue == this.colorHue &&
          other.nature == this.nature &&
          other.tracked == this.tracked &&
          other.systemKey == this.systemKey &&
          other.archived == this.archived &&
          other.createdAt == this.createdAt);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> icon;
  final Value<int?> colorHue;
  final Value<CategoryNature> nature;
  final Value<bool> tracked;
  final Value<SystemCategory?> systemKey;
  final Value<bool> archived;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorHue = const Value.absent(),
    this.nature = const Value.absent(),
    this.tracked = const Value.absent(),
    this.systemKey = const Value.absent(),
    this.archived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String name,
    required String icon,
    this.colorHue = const Value.absent(),
    required CategoryNature nature,
    this.tracked = const Value.absent(),
    this.systemKey = const Value.absent(),
    this.archived = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       icon = Value(icon),
       nature = Value(nature),
       createdAt = Value(createdAt);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<int>? colorHue,
    Expression<String>? nature,
    Expression<bool>? tracked,
    Expression<String>? systemKey,
    Expression<bool>? archived,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (colorHue != null) 'color_hue': colorHue,
      if (nature != null) 'nature': nature,
      if (tracked != null) 'tracked': tracked,
      if (systemKey != null) 'system_key': systemKey,
      if (archived != null) 'archived': archived,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? icon,
    Value<int?>? colorHue,
    Value<CategoryNature>? nature,
    Value<bool>? tracked,
    Value<SystemCategory?>? systemKey,
    Value<bool>? archived,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorHue: colorHue ?? this.colorHue,
      nature: nature ?? this.nature,
      tracked: tracked ?? this.tracked,
      systemKey: systemKey ?? this.systemKey,
      archived: archived ?? this.archived,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorHue.present) {
      map['color_hue'] = Variable<int>(colorHue.value);
    }
    if (nature.present) {
      map['nature'] = Variable<String>(
        $CategoriesTable.$converternature.toSql(nature.value),
      );
    }
    if (tracked.present) {
      map['tracked'] = Variable<bool>(tracked.value);
    }
    if (systemKey.present) {
      map['system_key'] = Variable<String>(
        $CategoriesTable.$convertersystemKeyn.toSql(systemKey.value),
      );
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorHue: $colorHue, ')
          ..write('nature: $nature, ')
          ..write('tracked: $tracked, ')
          ..write('systemKey: $systemKey, ')
          ..write('archived: $archived, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StatementsTable extends Statements
    with TableInfo<$StatementsTable, StatementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StatementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<YearMonth, int> referenceMonth =
      GeneratedColumn<int>(
        'reference_month',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<YearMonth>($StatementsTable.$converterreferenceMonth);
  static const VerificationMeta _closingDateMeta = const VerificationMeta(
    'closingDate',
  );
  @override
  late final GeneratedColumn<DateTime> closingDate = GeneratedColumn<DateTime>(
    'closing_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _printedTotalCentsMeta = const VerificationMeta(
    'printedTotalCents',
  );
  @override
  late final GeneratedColumn<int> printedTotalCents = GeneratedColumn<int>(
    'printed_total_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    referenceMonth,
    closingDate,
    dueDate,
    printedTotalCents,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'statements';
  @override
  VerificationContext validateIntegrity(
    Insertable<StatementRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('closing_date')) {
      context.handle(
        _closingDateMeta,
        closingDate.isAcceptableOrUnknown(
          data['closing_date']!,
          _closingDateMeta,
        ),
      );
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    }
    if (data.containsKey('printed_total_cents')) {
      context.handle(
        _printedTotalCentsMeta,
        printedTotalCents.isAcceptableOrUnknown(
          data['printed_total_cents']!,
          _printedTotalCentsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StatementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StatementRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      referenceMonth: $StatementsTable.$converterreferenceMonth.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}reference_month'],
        )!,
      ),
      closingDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}closing_date'],
      ),
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      ),
      printedTotalCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}printed_total_cents'],
      ),
    );
  }

  @override
  $StatementsTable createAlias(String alias) {
    return $StatementsTable(attachedDatabase, alias);
  }

  static TypeConverter<YearMonth, int> $converterreferenceMonth =
      const YearMonthConverter();
}

class StatementRow extends DataClass implements Insertable<StatementRow> {
  final String id;
  final String accountId;
  final YearMonth referenceMonth;
  final DateTime? closingDate;
  final DateTime? dueDate;
  final int? printedTotalCents;
  const StatementRow({
    required this.id,
    required this.accountId,
    required this.referenceMonth,
    this.closingDate,
    this.dueDate,
    this.printedTotalCents,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    {
      map['reference_month'] = Variable<int>(
        $StatementsTable.$converterreferenceMonth.toSql(referenceMonth),
      );
    }
    if (!nullToAbsent || closingDate != null) {
      map['closing_date'] = Variable<DateTime>(closingDate);
    }
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<DateTime>(dueDate);
    }
    if (!nullToAbsent || printedTotalCents != null) {
      map['printed_total_cents'] = Variable<int>(printedTotalCents);
    }
    return map;
  }

  StatementsCompanion toCompanion(bool nullToAbsent) {
    return StatementsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      referenceMonth: Value(referenceMonth),
      closingDate: closingDate == null && nullToAbsent
          ? const Value.absent()
          : Value(closingDate),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      printedTotalCents: printedTotalCents == null && nullToAbsent
          ? const Value.absent()
          : Value(printedTotalCents),
    );
  }

  factory StatementRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StatementRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      referenceMonth: serializer.fromJson<YearMonth>(json['referenceMonth']),
      closingDate: serializer.fromJson<DateTime?>(json['closingDate']),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      printedTotalCents: serializer.fromJson<int?>(json['printedTotalCents']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'referenceMonth': serializer.toJson<YearMonth>(referenceMonth),
      'closingDate': serializer.toJson<DateTime?>(closingDate),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'printedTotalCents': serializer.toJson<int?>(printedTotalCents),
    };
  }

  StatementRow copyWith({
    String? id,
    String? accountId,
    YearMonth? referenceMonth,
    Value<DateTime?> closingDate = const Value.absent(),
    Value<DateTime?> dueDate = const Value.absent(),
    Value<int?> printedTotalCents = const Value.absent(),
  }) => StatementRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    referenceMonth: referenceMonth ?? this.referenceMonth,
    closingDate: closingDate.present ? closingDate.value : this.closingDate,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    printedTotalCents: printedTotalCents.present
        ? printedTotalCents.value
        : this.printedTotalCents,
  );
  StatementRow copyWithCompanion(StatementsCompanion data) {
    return StatementRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      referenceMonth: data.referenceMonth.present
          ? data.referenceMonth.value
          : this.referenceMonth,
      closingDate: data.closingDate.present
          ? data.closingDate.value
          : this.closingDate,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      printedTotalCents: data.printedTotalCents.present
          ? data.printedTotalCents.value
          : this.printedTotalCents,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StatementRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('referenceMonth: $referenceMonth, ')
          ..write('closingDate: $closingDate, ')
          ..write('dueDate: $dueDate, ')
          ..write('printedTotalCents: $printedTotalCents')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    referenceMonth,
    closingDate,
    dueDate,
    printedTotalCents,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StatementRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.referenceMonth == this.referenceMonth &&
          other.closingDate == this.closingDate &&
          other.dueDate == this.dueDate &&
          other.printedTotalCents == this.printedTotalCents);
}

class StatementsCompanion extends UpdateCompanion<StatementRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<YearMonth> referenceMonth;
  final Value<DateTime?> closingDate;
  final Value<DateTime?> dueDate;
  final Value<int?> printedTotalCents;
  final Value<int> rowid;
  const StatementsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.referenceMonth = const Value.absent(),
    this.closingDate = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.printedTotalCents = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StatementsCompanion.insert({
    required String id,
    required String accountId,
    required YearMonth referenceMonth,
    this.closingDate = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.printedTotalCents = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       referenceMonth = Value(referenceMonth);
  static Insertable<StatementRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<int>? referenceMonth,
    Expression<DateTime>? closingDate,
    Expression<DateTime>? dueDate,
    Expression<int>? printedTotalCents,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (referenceMonth != null) 'reference_month': referenceMonth,
      if (closingDate != null) 'closing_date': closingDate,
      if (dueDate != null) 'due_date': dueDate,
      if (printedTotalCents != null) 'printed_total_cents': printedTotalCents,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StatementsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<YearMonth>? referenceMonth,
    Value<DateTime?>? closingDate,
    Value<DateTime?>? dueDate,
    Value<int?>? printedTotalCents,
    Value<int>? rowid,
  }) {
    return StatementsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      referenceMonth: referenceMonth ?? this.referenceMonth,
      closingDate: closingDate ?? this.closingDate,
      dueDate: dueDate ?? this.dueDate,
      printedTotalCents: printedTotalCents ?? this.printedTotalCents,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (referenceMonth.present) {
      map['reference_month'] = Variable<int>(
        $StatementsTable.$converterreferenceMonth.toSql(referenceMonth.value),
      );
    }
    if (closingDate.present) {
      map['closing_date'] = Variable<DateTime>(closingDate.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (printedTotalCents.present) {
      map['printed_total_cents'] = Variable<int>(printedTotalCents.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StatementsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('referenceMonth: $referenceMonth, ')
          ..write('closingDate: $closingDate, ')
          ..write('dueDate: $dueDate, ')
          ..write('printedTotalCents: $printedTotalCents, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ImportBatchesTable extends ImportBatches
    with TableInfo<$ImportBatchesTable, ImportBatchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportBatchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _statementIdMeta = const VerificationMeta(
    'statementId',
  );
  @override
  late final GeneratedColumn<String> statementId = GeneratedColumn<String>(
    'statement_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES statements (id)',
    ),
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileHashMeta = const VerificationMeta(
    'fileHash',
  );
  @override
  late final GeneratedColumn<String> fileHash = GeneratedColumn<String>(
    'file_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BatchStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BatchStatus>($ImportBatchesTable.$converterstatus);
  static const VerificationMeta _periodStartMeta = const VerificationMeta(
    'periodStart',
  );
  @override
  late final GeneratedColumn<DateTime> periodStart = GeneratedColumn<DateTime>(
    'period_start',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _periodEndMeta = const VerificationMeta(
    'periodEnd',
  );
  @override
  late final GeneratedColumn<DateTime> periodEnd = GeneratedColumn<DateTime>(
    'period_end',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readCountMeta = const VerificationMeta(
    'readCount',
  );
  @override
  late final GeneratedColumn<int> readCount = GeneratedColumn<int>(
    'read_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ignoredCountMeta = const VerificationMeta(
    'ignoredCount',
  );
  @override
  late final GeneratedColumn<int> ignoredCount = GeneratedColumn<int>(
    'ignored_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ignoredLinesMeta = const VerificationMeta(
    'ignoredLines',
  );
  @override
  late final GeneratedColumn<String> ignoredLines = GeneratedColumn<String>(
    'ignored_lines',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _wizardStepMeta = const VerificationMeta(
    'wizardStep',
  );
  @override
  late final GeneratedColumn<int> wizardStep = GeneratedColumn<int>(
    'wizard_step',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _reconciledAtMeta = const VerificationMeta(
    'reconciledAt',
  );
  @override
  late final GeneratedColumn<DateTime> reconciledAt = GeneratedColumn<DateTime>(
    'reconciled_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confirmedAtMeta = const VerificationMeta(
    'confirmedAt',
  );
  @override
  late final GeneratedColumn<DateTime> confirmedAt = GeneratedColumn<DateTime>(
    'confirmed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    statementId,
    fileName,
    fileHash,
    format,
    status,
    periodStart,
    periodEnd,
    readCount,
    ignoredCount,
    ignoredLines,
    wizardStep,
    reconciledAt,
    createdAt,
    confirmedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'import_batches';
  @override
  VerificationContext validateIntegrity(
    Insertable<ImportBatchRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('statement_id')) {
      context.handle(
        _statementIdMeta,
        statementId.isAcceptableOrUnknown(
          data['statement_id']!,
          _statementIdMeta,
        ),
      );
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('file_hash')) {
      context.handle(
        _fileHashMeta,
        fileHash.isAcceptableOrUnknown(data['file_hash']!, _fileHashMeta),
      );
    } else if (isInserting) {
      context.missing(_fileHashMeta);
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    } else if (isInserting) {
      context.missing(_formatMeta);
    }
    if (data.containsKey('period_start')) {
      context.handle(
        _periodStartMeta,
        periodStart.isAcceptableOrUnknown(
          data['period_start']!,
          _periodStartMeta,
        ),
      );
    }
    if (data.containsKey('period_end')) {
      context.handle(
        _periodEndMeta,
        periodEnd.isAcceptableOrUnknown(data['period_end']!, _periodEndMeta),
      );
    }
    if (data.containsKey('read_count')) {
      context.handle(
        _readCountMeta,
        readCount.isAcceptableOrUnknown(data['read_count']!, _readCountMeta),
      );
    }
    if (data.containsKey('ignored_count')) {
      context.handle(
        _ignoredCountMeta,
        ignoredCount.isAcceptableOrUnknown(
          data['ignored_count']!,
          _ignoredCountMeta,
        ),
      );
    }
    if (data.containsKey('ignored_lines')) {
      context.handle(
        _ignoredLinesMeta,
        ignoredLines.isAcceptableOrUnknown(
          data['ignored_lines']!,
          _ignoredLinesMeta,
        ),
      );
    }
    if (data.containsKey('wizard_step')) {
      context.handle(
        _wizardStepMeta,
        wizardStep.isAcceptableOrUnknown(data['wizard_step']!, _wizardStepMeta),
      );
    }
    if (data.containsKey('reconciled_at')) {
      context.handle(
        _reconciledAtMeta,
        reconciledAt.isAcceptableOrUnknown(
          data['reconciled_at']!,
          _reconciledAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('confirmed_at')) {
      context.handle(
        _confirmedAtMeta,
        confirmedAt.isAcceptableOrUnknown(
          data['confirmed_at']!,
          _confirmedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ImportBatchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportBatchRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      statementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}statement_id'],
      ),
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      fileHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_hash'],
      )!,
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format'],
      )!,
      status: $ImportBatchesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      periodStart: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}period_start'],
      ),
      periodEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}period_end'],
      ),
      readCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}read_count'],
      )!,
      ignoredCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ignored_count'],
      )!,
      ignoredLines: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ignored_lines'],
      )!,
      wizardStep: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wizard_step'],
      )!,
      reconciledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reconciled_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      confirmedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}confirmed_at'],
      ),
    );
  }

  @override
  $ImportBatchesTable createAlias(String alias) {
    return $ImportBatchesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BatchStatus, String, String> $converterstatus =
      const EnumNameConverter<BatchStatus>(BatchStatus.values);
}

class ImportBatchRow extends DataClass implements Insertable<ImportBatchRow> {
  final String id;
  final String? accountId;
  final String? statementId;
  final String fileName;

  /// R5.1: arquivo repetido. Não é único: um lote desfeito pode voltar.
  final String fileHash;
  final String format;
  final BatchStatus status;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final int readCount;
  final int ignoredCount;

  /// R4.5: linhas ignoradas com motivo, em JSON.
  final String ignoredLines;

  /// Legado do wizard de 5 etapas: o recebimento agora é uma tela só e a
  /// coluna não é mais lida nem gravada. Fica para não exigir migration.
  final int wizardStep;

  /// R11.1: quando a conciliação rodou para este lote. Ela roda uma vez só ao
  /// abrir o resultado do recebimento: sair e voltar não desfaz as escolhas.
  final DateTime? reconciledAt;
  final DateTime createdAt;
  final DateTime? confirmedAt;
  const ImportBatchRow({
    required this.id,
    this.accountId,
    this.statementId,
    required this.fileName,
    required this.fileHash,
    required this.format,
    required this.status,
    this.periodStart,
    this.periodEnd,
    required this.readCount,
    required this.ignoredCount,
    required this.ignoredLines,
    required this.wizardStep,
    this.reconciledAt,
    required this.createdAt,
    this.confirmedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || statementId != null) {
      map['statement_id'] = Variable<String>(statementId);
    }
    map['file_name'] = Variable<String>(fileName);
    map['file_hash'] = Variable<String>(fileHash);
    map['format'] = Variable<String>(format);
    {
      map['status'] = Variable<String>(
        $ImportBatchesTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || periodStart != null) {
      map['period_start'] = Variable<DateTime>(periodStart);
    }
    if (!nullToAbsent || periodEnd != null) {
      map['period_end'] = Variable<DateTime>(periodEnd);
    }
    map['read_count'] = Variable<int>(readCount);
    map['ignored_count'] = Variable<int>(ignoredCount);
    map['ignored_lines'] = Variable<String>(ignoredLines);
    map['wizard_step'] = Variable<int>(wizardStep);
    if (!nullToAbsent || reconciledAt != null) {
      map['reconciled_at'] = Variable<DateTime>(reconciledAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || confirmedAt != null) {
      map['confirmed_at'] = Variable<DateTime>(confirmedAt);
    }
    return map;
  }

  ImportBatchesCompanion toCompanion(bool nullToAbsent) {
    return ImportBatchesCompanion(
      id: Value(id),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      statementId: statementId == null && nullToAbsent
          ? const Value.absent()
          : Value(statementId),
      fileName: Value(fileName),
      fileHash: Value(fileHash),
      format: Value(format),
      status: Value(status),
      periodStart: periodStart == null && nullToAbsent
          ? const Value.absent()
          : Value(periodStart),
      periodEnd: periodEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(periodEnd),
      readCount: Value(readCount),
      ignoredCount: Value(ignoredCount),
      ignoredLines: Value(ignoredLines),
      wizardStep: Value(wizardStep),
      reconciledAt: reconciledAt == null && nullToAbsent
          ? const Value.absent()
          : Value(reconciledAt),
      createdAt: Value(createdAt),
      confirmedAt: confirmedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(confirmedAt),
    );
  }

  factory ImportBatchRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportBatchRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      statementId: serializer.fromJson<String?>(json['statementId']),
      fileName: serializer.fromJson<String>(json['fileName']),
      fileHash: serializer.fromJson<String>(json['fileHash']),
      format: serializer.fromJson<String>(json['format']),
      status: $ImportBatchesTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      periodStart: serializer.fromJson<DateTime?>(json['periodStart']),
      periodEnd: serializer.fromJson<DateTime?>(json['periodEnd']),
      readCount: serializer.fromJson<int>(json['readCount']),
      ignoredCount: serializer.fromJson<int>(json['ignoredCount']),
      ignoredLines: serializer.fromJson<String>(json['ignoredLines']),
      wizardStep: serializer.fromJson<int>(json['wizardStep']),
      reconciledAt: serializer.fromJson<DateTime?>(json['reconciledAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      confirmedAt: serializer.fromJson<DateTime?>(json['confirmedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String?>(accountId),
      'statementId': serializer.toJson<String?>(statementId),
      'fileName': serializer.toJson<String>(fileName),
      'fileHash': serializer.toJson<String>(fileHash),
      'format': serializer.toJson<String>(format),
      'status': serializer.toJson<String>(
        $ImportBatchesTable.$converterstatus.toJson(status),
      ),
      'periodStart': serializer.toJson<DateTime?>(periodStart),
      'periodEnd': serializer.toJson<DateTime?>(periodEnd),
      'readCount': serializer.toJson<int>(readCount),
      'ignoredCount': serializer.toJson<int>(ignoredCount),
      'ignoredLines': serializer.toJson<String>(ignoredLines),
      'wizardStep': serializer.toJson<int>(wizardStep),
      'reconciledAt': serializer.toJson<DateTime?>(reconciledAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'confirmedAt': serializer.toJson<DateTime?>(confirmedAt),
    };
  }

  ImportBatchRow copyWith({
    String? id,
    Value<String?> accountId = const Value.absent(),
    Value<String?> statementId = const Value.absent(),
    String? fileName,
    String? fileHash,
    String? format,
    BatchStatus? status,
    Value<DateTime?> periodStart = const Value.absent(),
    Value<DateTime?> periodEnd = const Value.absent(),
    int? readCount,
    int? ignoredCount,
    String? ignoredLines,
    int? wizardStep,
    Value<DateTime?> reconciledAt = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> confirmedAt = const Value.absent(),
  }) => ImportBatchRow(
    id: id ?? this.id,
    accountId: accountId.present ? accountId.value : this.accountId,
    statementId: statementId.present ? statementId.value : this.statementId,
    fileName: fileName ?? this.fileName,
    fileHash: fileHash ?? this.fileHash,
    format: format ?? this.format,
    status: status ?? this.status,
    periodStart: periodStart.present ? periodStart.value : this.periodStart,
    periodEnd: periodEnd.present ? periodEnd.value : this.periodEnd,
    readCount: readCount ?? this.readCount,
    ignoredCount: ignoredCount ?? this.ignoredCount,
    ignoredLines: ignoredLines ?? this.ignoredLines,
    wizardStep: wizardStep ?? this.wizardStep,
    reconciledAt: reconciledAt.present ? reconciledAt.value : this.reconciledAt,
    createdAt: createdAt ?? this.createdAt,
    confirmedAt: confirmedAt.present ? confirmedAt.value : this.confirmedAt,
  );
  ImportBatchRow copyWithCompanion(ImportBatchesCompanion data) {
    return ImportBatchRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      statementId: data.statementId.present
          ? data.statementId.value
          : this.statementId,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      fileHash: data.fileHash.present ? data.fileHash.value : this.fileHash,
      format: data.format.present ? data.format.value : this.format,
      status: data.status.present ? data.status.value : this.status,
      periodStart: data.periodStart.present
          ? data.periodStart.value
          : this.periodStart,
      periodEnd: data.periodEnd.present ? data.periodEnd.value : this.periodEnd,
      readCount: data.readCount.present ? data.readCount.value : this.readCount,
      ignoredCount: data.ignoredCount.present
          ? data.ignoredCount.value
          : this.ignoredCount,
      ignoredLines: data.ignoredLines.present
          ? data.ignoredLines.value
          : this.ignoredLines,
      wizardStep: data.wizardStep.present
          ? data.wizardStep.value
          : this.wizardStep,
      reconciledAt: data.reconciledAt.present
          ? data.reconciledAt.value
          : this.reconciledAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      confirmedAt: data.confirmedAt.present
          ? data.confirmedAt.value
          : this.confirmedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportBatchRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('statementId: $statementId, ')
          ..write('fileName: $fileName, ')
          ..write('fileHash: $fileHash, ')
          ..write('format: $format, ')
          ..write('status: $status, ')
          ..write('periodStart: $periodStart, ')
          ..write('periodEnd: $periodEnd, ')
          ..write('readCount: $readCount, ')
          ..write('ignoredCount: $ignoredCount, ')
          ..write('ignoredLines: $ignoredLines, ')
          ..write('wizardStep: $wizardStep, ')
          ..write('reconciledAt: $reconciledAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('confirmedAt: $confirmedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    statementId,
    fileName,
    fileHash,
    format,
    status,
    periodStart,
    periodEnd,
    readCount,
    ignoredCount,
    ignoredLines,
    wizardStep,
    reconciledAt,
    createdAt,
    confirmedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportBatchRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.statementId == this.statementId &&
          other.fileName == this.fileName &&
          other.fileHash == this.fileHash &&
          other.format == this.format &&
          other.status == this.status &&
          other.periodStart == this.periodStart &&
          other.periodEnd == this.periodEnd &&
          other.readCount == this.readCount &&
          other.ignoredCount == this.ignoredCount &&
          other.ignoredLines == this.ignoredLines &&
          other.wizardStep == this.wizardStep &&
          other.reconciledAt == this.reconciledAt &&
          other.createdAt == this.createdAt &&
          other.confirmedAt == this.confirmedAt);
}

class ImportBatchesCompanion extends UpdateCompanion<ImportBatchRow> {
  final Value<String> id;
  final Value<String?> accountId;
  final Value<String?> statementId;
  final Value<String> fileName;
  final Value<String> fileHash;
  final Value<String> format;
  final Value<BatchStatus> status;
  final Value<DateTime?> periodStart;
  final Value<DateTime?> periodEnd;
  final Value<int> readCount;
  final Value<int> ignoredCount;
  final Value<String> ignoredLines;
  final Value<int> wizardStep;
  final Value<DateTime?> reconciledAt;
  final Value<DateTime> createdAt;
  final Value<DateTime?> confirmedAt;
  final Value<int> rowid;
  const ImportBatchesCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.statementId = const Value.absent(),
    this.fileName = const Value.absent(),
    this.fileHash = const Value.absent(),
    this.format = const Value.absent(),
    this.status = const Value.absent(),
    this.periodStart = const Value.absent(),
    this.periodEnd = const Value.absent(),
    this.readCount = const Value.absent(),
    this.ignoredCount = const Value.absent(),
    this.ignoredLines = const Value.absent(),
    this.wizardStep = const Value.absent(),
    this.reconciledAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.confirmedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImportBatchesCompanion.insert({
    required String id,
    this.accountId = const Value.absent(),
    this.statementId = const Value.absent(),
    required String fileName,
    required String fileHash,
    required String format,
    required BatchStatus status,
    this.periodStart = const Value.absent(),
    this.periodEnd = const Value.absent(),
    this.readCount = const Value.absent(),
    this.ignoredCount = const Value.absent(),
    this.ignoredLines = const Value.absent(),
    this.wizardStep = const Value.absent(),
    this.reconciledAt = const Value.absent(),
    required DateTime createdAt,
    this.confirmedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fileName = Value(fileName),
       fileHash = Value(fileHash),
       format = Value(format),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<ImportBatchRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? statementId,
    Expression<String>? fileName,
    Expression<String>? fileHash,
    Expression<String>? format,
    Expression<String>? status,
    Expression<DateTime>? periodStart,
    Expression<DateTime>? periodEnd,
    Expression<int>? readCount,
    Expression<int>? ignoredCount,
    Expression<String>? ignoredLines,
    Expression<int>? wizardStep,
    Expression<DateTime>? reconciledAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? confirmedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (statementId != null) 'statement_id': statementId,
      if (fileName != null) 'file_name': fileName,
      if (fileHash != null) 'file_hash': fileHash,
      if (format != null) 'format': format,
      if (status != null) 'status': status,
      if (periodStart != null) 'period_start': periodStart,
      if (periodEnd != null) 'period_end': periodEnd,
      if (readCount != null) 'read_count': readCount,
      if (ignoredCount != null) 'ignored_count': ignoredCount,
      if (ignoredLines != null) 'ignored_lines': ignoredLines,
      if (wizardStep != null) 'wizard_step': wizardStep,
      if (reconciledAt != null) 'reconciled_at': reconciledAt,
      if (createdAt != null) 'created_at': createdAt,
      if (confirmedAt != null) 'confirmed_at': confirmedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImportBatchesCompanion copyWith({
    Value<String>? id,
    Value<String?>? accountId,
    Value<String?>? statementId,
    Value<String>? fileName,
    Value<String>? fileHash,
    Value<String>? format,
    Value<BatchStatus>? status,
    Value<DateTime?>? periodStart,
    Value<DateTime?>? periodEnd,
    Value<int>? readCount,
    Value<int>? ignoredCount,
    Value<String>? ignoredLines,
    Value<int>? wizardStep,
    Value<DateTime?>? reconciledAt,
    Value<DateTime>? createdAt,
    Value<DateTime?>? confirmedAt,
    Value<int>? rowid,
  }) {
    return ImportBatchesCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      statementId: statementId ?? this.statementId,
      fileName: fileName ?? this.fileName,
      fileHash: fileHash ?? this.fileHash,
      format: format ?? this.format,
      status: status ?? this.status,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      readCount: readCount ?? this.readCount,
      ignoredCount: ignoredCount ?? this.ignoredCount,
      ignoredLines: ignoredLines ?? this.ignoredLines,
      wizardStep: wizardStep ?? this.wizardStep,
      reconciledAt: reconciledAt ?? this.reconciledAt,
      createdAt: createdAt ?? this.createdAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (statementId.present) {
      map['statement_id'] = Variable<String>(statementId.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (fileHash.present) {
      map['file_hash'] = Variable<String>(fileHash.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(format.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $ImportBatchesTable.$converterstatus.toSql(status.value),
      );
    }
    if (periodStart.present) {
      map['period_start'] = Variable<DateTime>(periodStart.value);
    }
    if (periodEnd.present) {
      map['period_end'] = Variable<DateTime>(periodEnd.value);
    }
    if (readCount.present) {
      map['read_count'] = Variable<int>(readCount.value);
    }
    if (ignoredCount.present) {
      map['ignored_count'] = Variable<int>(ignoredCount.value);
    }
    if (ignoredLines.present) {
      map['ignored_lines'] = Variable<String>(ignoredLines.value);
    }
    if (wizardStep.present) {
      map['wizard_step'] = Variable<int>(wizardStep.value);
    }
    if (reconciledAt.present) {
      map['reconciled_at'] = Variable<DateTime>(reconciledAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (confirmedAt.present) {
      map['confirmed_at'] = Variable<DateTime>(confirmedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportBatchesCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('statementId: $statementId, ')
          ..write('fileName: $fileName, ')
          ..write('fileHash: $fileHash, ')
          ..write('format: $format, ')
          ..write('status: $status, ')
          ..write('periodStart: $periodStart, ')
          ..write('periodEnd: $periodEnd, ')
          ..write('readCount: $readCount, ')
          ..write('ignoredCount: $ignoredCount, ')
          ..write('ignoredLines: $ignoredLines, ')
          ..write('wizardStep: $wizardStep, ')
          ..write('reconciledAt: $reconciledAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InstallmentGroupsTable extends InstallmentGroups
    with TableInfo<$InstallmentGroupsTable, InstallmentGroupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InstallmentGroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _cleanDescriptionMeta = const VerificationMeta(
    'cleanDescription',
  );
  @override
  late final GeneratedColumn<String> cleanDescription = GeneratedColumn<String>(
    'clean_description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalInstallmentsMeta = const VerificationMeta(
    'totalInstallments',
  );
  @override
  late final GeneratedColumn<int> totalInstallments = GeneratedColumn<int>(
    'total_installments',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _installmentAmountCentsMeta =
      const VerificationMeta('installmentAmountCents');
  @override
  late final GeneratedColumn<int> installmentAmountCents = GeneratedColumn<int>(
    'installment_amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _purchaseDateMeta = const VerificationMeta(
    'purchaseDate',
  );
  @override
  late final GeneratedColumn<DateTime> purchaseDate = GeneratedColumn<DateTime>(
    'purchase_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    cleanDescription,
    totalInstallments,
    installmentAmountCents,
    purchaseDate,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'installment_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<InstallmentGroupRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('clean_description')) {
      context.handle(
        _cleanDescriptionMeta,
        cleanDescription.isAcceptableOrUnknown(
          data['clean_description']!,
          _cleanDescriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cleanDescriptionMeta);
    }
    if (data.containsKey('total_installments')) {
      context.handle(
        _totalInstallmentsMeta,
        totalInstallments.isAcceptableOrUnknown(
          data['total_installments']!,
          _totalInstallmentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalInstallmentsMeta);
    }
    if (data.containsKey('installment_amount_cents')) {
      context.handle(
        _installmentAmountCentsMeta,
        installmentAmountCents.isAcceptableOrUnknown(
          data['installment_amount_cents']!,
          _installmentAmountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_installmentAmountCentsMeta);
    }
    if (data.containsKey('purchase_date')) {
      context.handle(
        _purchaseDateMeta,
        purchaseDate.isAcceptableOrUnknown(
          data['purchase_date']!,
          _purchaseDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_purchaseDateMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InstallmentGroupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InstallmentGroupRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      cleanDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clean_description'],
      )!,
      totalInstallments: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_installments'],
      )!,
      installmentAmountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_amount_cents'],
      )!,
      purchaseDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}purchase_date'],
      )!,
    );
  }

  @override
  $InstallmentGroupsTable createAlias(String alias) {
    return $InstallmentGroupsTable(attachedDatabase, alias);
  }
}

class InstallmentGroupRow extends DataClass
    implements Insertable<InstallmentGroupRow> {
  final String id;
  final String accountId;
  final String cleanDescription;
  final int totalInstallments;
  final int installmentAmountCents;
  final DateTime purchaseDate;
  const InstallmentGroupRow({
    required this.id,
    required this.accountId,
    required this.cleanDescription,
    required this.totalInstallments,
    required this.installmentAmountCents,
    required this.purchaseDate,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['clean_description'] = Variable<String>(cleanDescription);
    map['total_installments'] = Variable<int>(totalInstallments);
    map['installment_amount_cents'] = Variable<int>(installmentAmountCents);
    map['purchase_date'] = Variable<DateTime>(purchaseDate);
    return map;
  }

  InstallmentGroupsCompanion toCompanion(bool nullToAbsent) {
    return InstallmentGroupsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      cleanDescription: Value(cleanDescription),
      totalInstallments: Value(totalInstallments),
      installmentAmountCents: Value(installmentAmountCents),
      purchaseDate: Value(purchaseDate),
    );
  }

  factory InstallmentGroupRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InstallmentGroupRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      cleanDescription: serializer.fromJson<String>(json['cleanDescription']),
      totalInstallments: serializer.fromJson<int>(json['totalInstallments']),
      installmentAmountCents: serializer.fromJson<int>(
        json['installmentAmountCents'],
      ),
      purchaseDate: serializer.fromJson<DateTime>(json['purchaseDate']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'cleanDescription': serializer.toJson<String>(cleanDescription),
      'totalInstallments': serializer.toJson<int>(totalInstallments),
      'installmentAmountCents': serializer.toJson<int>(installmentAmountCents),
      'purchaseDate': serializer.toJson<DateTime>(purchaseDate),
    };
  }

  InstallmentGroupRow copyWith({
    String? id,
    String? accountId,
    String? cleanDescription,
    int? totalInstallments,
    int? installmentAmountCents,
    DateTime? purchaseDate,
  }) => InstallmentGroupRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    cleanDescription: cleanDescription ?? this.cleanDescription,
    totalInstallments: totalInstallments ?? this.totalInstallments,
    installmentAmountCents:
        installmentAmountCents ?? this.installmentAmountCents,
    purchaseDate: purchaseDate ?? this.purchaseDate,
  );
  InstallmentGroupRow copyWithCompanion(InstallmentGroupsCompanion data) {
    return InstallmentGroupRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      cleanDescription: data.cleanDescription.present
          ? data.cleanDescription.value
          : this.cleanDescription,
      totalInstallments: data.totalInstallments.present
          ? data.totalInstallments.value
          : this.totalInstallments,
      installmentAmountCents: data.installmentAmountCents.present
          ? data.installmentAmountCents.value
          : this.installmentAmountCents,
      purchaseDate: data.purchaseDate.present
          ? data.purchaseDate.value
          : this.purchaseDate,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InstallmentGroupRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('cleanDescription: $cleanDescription, ')
          ..write('totalInstallments: $totalInstallments, ')
          ..write('installmentAmountCents: $installmentAmountCents, ')
          ..write('purchaseDate: $purchaseDate')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    cleanDescription,
    totalInstallments,
    installmentAmountCents,
    purchaseDate,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InstallmentGroupRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.cleanDescription == this.cleanDescription &&
          other.totalInstallments == this.totalInstallments &&
          other.installmentAmountCents == this.installmentAmountCents &&
          other.purchaseDate == this.purchaseDate);
}

class InstallmentGroupsCompanion extends UpdateCompanion<InstallmentGroupRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> cleanDescription;
  final Value<int> totalInstallments;
  final Value<int> installmentAmountCents;
  final Value<DateTime> purchaseDate;
  final Value<int> rowid;
  const InstallmentGroupsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.cleanDescription = const Value.absent(),
    this.totalInstallments = const Value.absent(),
    this.installmentAmountCents = const Value.absent(),
    this.purchaseDate = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InstallmentGroupsCompanion.insert({
    required String id,
    required String accountId,
    required String cleanDescription,
    required int totalInstallments,
    required int installmentAmountCents,
    required DateTime purchaseDate,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       cleanDescription = Value(cleanDescription),
       totalInstallments = Value(totalInstallments),
       installmentAmountCents = Value(installmentAmountCents),
       purchaseDate = Value(purchaseDate);
  static Insertable<InstallmentGroupRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? cleanDescription,
    Expression<int>? totalInstallments,
    Expression<int>? installmentAmountCents,
    Expression<DateTime>? purchaseDate,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (cleanDescription != null) 'clean_description': cleanDescription,
      if (totalInstallments != null) 'total_installments': totalInstallments,
      if (installmentAmountCents != null)
        'installment_amount_cents': installmentAmountCents,
      if (purchaseDate != null) 'purchase_date': purchaseDate,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InstallmentGroupsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? cleanDescription,
    Value<int>? totalInstallments,
    Value<int>? installmentAmountCents,
    Value<DateTime>? purchaseDate,
    Value<int>? rowid,
  }) {
    return InstallmentGroupsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      cleanDescription: cleanDescription ?? this.cleanDescription,
      totalInstallments: totalInstallments ?? this.totalInstallments,
      installmentAmountCents:
          installmentAmountCents ?? this.installmentAmountCents,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (cleanDescription.present) {
      map['clean_description'] = Variable<String>(cleanDescription.value);
    }
    if (totalInstallments.present) {
      map['total_installments'] = Variable<int>(totalInstallments.value);
    }
    if (installmentAmountCents.present) {
      map['installment_amount_cents'] = Variable<int>(
        installmentAmountCents.value,
      );
    }
    if (purchaseDate.present) {
      map['purchase_date'] = Variable<DateTime>(purchaseDate.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InstallmentGroupsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('cleanDescription: $cleanDescription, ')
          ..write('totalInstallments: $totalInstallments, ')
          ..write('installmentAmountCents: $installmentAmountCents, ')
          ..write('purchaseDate: $purchaseDate, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, TransactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _statementIdMeta = const VerificationMeta(
    'statementId',
  );
  @override
  late final GeneratedColumn<String> statementId = GeneratedColumn<String>(
    'statement_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES statements (id)',
    ),
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta(
    'batchId',
  );
  @override
  late final GeneratedColumn<String> batchId = GeneratedColumn<String>(
    'batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES import_batches (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<TransactionOrigin, String>
  origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<TransactionOrigin>($TransactionsTable.$converterorigin);
  static const VerificationMeta _purchaseDateMeta = const VerificationMeta(
    'purchaseDate',
  );
  @override
  late final GeneratedColumn<DateTime> purchaseDate = GeneratedColumn<DateTime>(
    'purchase_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<YearMonth, int> competence =
      GeneratedColumn<int>(
        'competence',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<YearMonth>($TransactionsTable.$convertercompetence);
  static const VerificationMeta _originalDescriptionMeta =
      const VerificationMeta('originalDescription');
  @override
  late final GeneratedColumn<String> originalDescription =
      GeneratedColumn<String>(
        'original_description',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _cleanDescriptionMeta = const VerificationMeta(
    'cleanDescription',
  );
  @override
  late final GeneratedColumn<String> cleanDescription = GeneratedColumn<String>(
    'clean_description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TransactionType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TransactionType>($TransactionsTable.$convertertype);
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _ownTransferMeta = const VerificationMeta(
    'ownTransfer',
  );
  @override
  late final GeneratedColumn<bool> ownTransfer = GeneratedColumn<bool>(
    'own_transfer',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("own_transfer" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _installmentGroupIdMeta =
      const VerificationMeta('installmentGroupId');
  @override
  late final GeneratedColumn<String> installmentGroupId =
      GeneratedColumn<String>(
        'installment_group_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES installment_groups (id)',
        ),
      );
  static const VerificationMeta _installmentNumberMeta = const VerificationMeta(
    'installmentNumber',
  );
  @override
  late final GeneratedColumn<int> installmentNumber = GeneratedColumn<int>(
    'installment_number',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _installmentTotalMeta = const VerificationMeta(
    'installmentTotal',
  );
  @override
  late final GeneratedColumn<int> installmentTotal = GeneratedColumn<int>(
    'installment_total',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originalCurrencyMeta = const VerificationMeta(
    'originalCurrency',
  );
  @override
  late final GeneratedColumn<String> originalCurrency = GeneratedColumn<String>(
    'original_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originalAmountCentsMeta =
      const VerificationMeta('originalAmountCents');
  @override
  late final GeneratedColumn<int> originalAmountCents = GeneratedColumn<int>(
    'original_amount_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RecordStatus, String>
  recordStatus = GeneratedColumn<String>(
    'record_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<RecordStatus>($TransactionsTable.$converterrecordStatus);
  static const VerificationMeta _includedInBatchMeta = const VerificationMeta(
    'includedInBatch',
  );
  @override
  late final GeneratedColumn<bool> includedInBatch = GeneratedColumn<bool>(
    'included_in_batch',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("included_in_batch" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DedupFlag, String> duplicateFlag =
      GeneratedColumn<String>(
        'duplicate_flag',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(DedupFlag.none.name),
      ).withConverter<DedupFlag>($TransactionsTable.$converterduplicateFlag);
  static const VerificationMeta _duplicateOfIdMeta = const VerificationMeta(
    'duplicateOfId',
  );
  @override
  late final GeneratedColumn<String> duplicateOfId = GeneratedColumn<String>(
    'duplicate_of_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReconciliationStatus?, String>
  reconciliationStatus =
      GeneratedColumn<String>(
        'reconciliation_status',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ReconciliationStatus?>(
        $TransactionsTable.$converterreconciliationStatusn,
      );
  static const VerificationMeta _reconciledWithIdMeta = const VerificationMeta(
    'reconciledWithId',
  );
  @override
  late final GeneratedColumn<String> reconciledWithId = GeneratedColumn<String>(
    'reconciled_with_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PairKind?, String> pairKind =
      GeneratedColumn<String>(
        'pair_kind',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<PairKind?>($TransactionsTable.$converterpairKindn);
  static const VerificationMeta _pairDeclinedMeta = const VerificationMeta(
    'pairDeclined',
  );
  @override
  late final GeneratedColumn<bool> pairDeclined = GeneratedColumn<bool>(
    'pair_declined',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pair_declined" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _dedupHashMeta = const VerificationMeta(
    'dedupHash',
  );
  @override
  late final GeneratedColumn<String> dedupHash = GeneratedColumn<String>(
    'dedup_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _othersCentsMeta = const VerificationMeta(
    'othersCents',
  );
  @override
  late final GeneratedColumn<int> othersCents = GeneratedColumn<int>(
    'others_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sharesOneOffMeta = const VerificationMeta(
    'sharesOneOff',
  );
  @override
  late final GeneratedColumn<bool> sharesOneOff = GeneratedColumn<bool>(
    'shares_one_off',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("shares_one_off" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    statementId,
    batchId,
    origin,
    purchaseDate,
    competence,
    originalDescription,
    cleanDescription,
    amountCents,
    type,
    categoryId,
    ownTransfer,
    installmentGroupId,
    installmentNumber,
    installmentTotal,
    originalCurrency,
    originalAmountCents,
    recordStatus,
    includedInBatch,
    duplicateFlag,
    duplicateOfId,
    reconciliationStatus,
    reconciledWithId,
    pairKind,
    pairDeclined,
    dedupHash,
    note,
    othersCents,
    sharesOneOff,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('statement_id')) {
      context.handle(
        _statementIdMeta,
        statementId.isAcceptableOrUnknown(
          data['statement_id']!,
          _statementIdMeta,
        ),
      );
    }
    if (data.containsKey('batch_id')) {
      context.handle(
        _batchIdMeta,
        batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta),
      );
    }
    if (data.containsKey('purchase_date')) {
      context.handle(
        _purchaseDateMeta,
        purchaseDate.isAcceptableOrUnknown(
          data['purchase_date']!,
          _purchaseDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_purchaseDateMeta);
    }
    if (data.containsKey('original_description')) {
      context.handle(
        _originalDescriptionMeta,
        originalDescription.isAcceptableOrUnknown(
          data['original_description']!,
          _originalDescriptionMeta,
        ),
      );
    }
    if (data.containsKey('clean_description')) {
      context.handle(
        _cleanDescriptionMeta,
        cleanDescription.isAcceptableOrUnknown(
          data['clean_description']!,
          _cleanDescriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cleanDescriptionMeta);
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('own_transfer')) {
      context.handle(
        _ownTransferMeta,
        ownTransfer.isAcceptableOrUnknown(
          data['own_transfer']!,
          _ownTransferMeta,
        ),
      );
    }
    if (data.containsKey('installment_group_id')) {
      context.handle(
        _installmentGroupIdMeta,
        installmentGroupId.isAcceptableOrUnknown(
          data['installment_group_id']!,
          _installmentGroupIdMeta,
        ),
      );
    }
    if (data.containsKey('installment_number')) {
      context.handle(
        _installmentNumberMeta,
        installmentNumber.isAcceptableOrUnknown(
          data['installment_number']!,
          _installmentNumberMeta,
        ),
      );
    }
    if (data.containsKey('installment_total')) {
      context.handle(
        _installmentTotalMeta,
        installmentTotal.isAcceptableOrUnknown(
          data['installment_total']!,
          _installmentTotalMeta,
        ),
      );
    }
    if (data.containsKey('original_currency')) {
      context.handle(
        _originalCurrencyMeta,
        originalCurrency.isAcceptableOrUnknown(
          data['original_currency']!,
          _originalCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('original_amount_cents')) {
      context.handle(
        _originalAmountCentsMeta,
        originalAmountCents.isAcceptableOrUnknown(
          data['original_amount_cents']!,
          _originalAmountCentsMeta,
        ),
      );
    }
    if (data.containsKey('included_in_batch')) {
      context.handle(
        _includedInBatchMeta,
        includedInBatch.isAcceptableOrUnknown(
          data['included_in_batch']!,
          _includedInBatchMeta,
        ),
      );
    }
    if (data.containsKey('duplicate_of_id')) {
      context.handle(
        _duplicateOfIdMeta,
        duplicateOfId.isAcceptableOrUnknown(
          data['duplicate_of_id']!,
          _duplicateOfIdMeta,
        ),
      );
    }
    if (data.containsKey('reconciled_with_id')) {
      context.handle(
        _reconciledWithIdMeta,
        reconciledWithId.isAcceptableOrUnknown(
          data['reconciled_with_id']!,
          _reconciledWithIdMeta,
        ),
      );
    }
    if (data.containsKey('pair_declined')) {
      context.handle(
        _pairDeclinedMeta,
        pairDeclined.isAcceptableOrUnknown(
          data['pair_declined']!,
          _pairDeclinedMeta,
        ),
      );
    }
    if (data.containsKey('dedup_hash')) {
      context.handle(
        _dedupHashMeta,
        dedupHash.isAcceptableOrUnknown(data['dedup_hash']!, _dedupHashMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('others_cents')) {
      context.handle(
        _othersCentsMeta,
        othersCents.isAcceptableOrUnknown(
          data['others_cents']!,
          _othersCentsMeta,
        ),
      );
    }
    if (data.containsKey('shares_one_off')) {
      context.handle(
        _sharesOneOffMeta,
        sharesOneOff.isAcceptableOrUnknown(
          data['shares_one_off']!,
          _sharesOneOffMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      statementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}statement_id'],
      ),
      batchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_id'],
      ),
      origin: $TransactionsTable.$converterorigin.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}origin'],
        )!,
      ),
      purchaseDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}purchase_date'],
      )!,
      competence: $TransactionsTable.$convertercompetence.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}competence'],
        )!,
      ),
      originalDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_description'],
      ),
      cleanDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clean_description'],
      )!,
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      )!,
      type: $TransactionsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      ownTransfer: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}own_transfer'],
      )!,
      installmentGroupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}installment_group_id'],
      ),
      installmentNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_number'],
      ),
      installmentTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_total'],
      ),
      originalCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_currency'],
      ),
      originalAmountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}original_amount_cents'],
      ),
      recordStatus: $TransactionsTable.$converterrecordStatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}record_status'],
        )!,
      ),
      includedInBatch: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}included_in_batch'],
      )!,
      duplicateFlag: $TransactionsTable.$converterduplicateFlag.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}duplicate_flag'],
        )!,
      ),
      duplicateOfId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}duplicate_of_id'],
      ),
      reconciliationStatus: $TransactionsTable.$converterreconciliationStatusn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.string,
              data['${effectivePrefix}reconciliation_status'],
            ),
          ),
      reconciledWithId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reconciled_with_id'],
      ),
      pairKind: $TransactionsTable.$converterpairKindn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}pair_kind'],
        ),
      ),
      pairDeclined: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pair_declined'],
      )!,
      dedupHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedup_hash'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      othersCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}others_cents'],
      )!,
      sharesOneOff: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}shares_one_off'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TransactionOrigin, String, String>
  $converterorigin = const EnumNameConverter<TransactionOrigin>(
    TransactionOrigin.values,
  );
  static TypeConverter<YearMonth, int> $convertercompetence =
      const YearMonthConverter();
  static JsonTypeConverter2<TransactionType, String, String> $convertertype =
      const EnumNameConverter<TransactionType>(TransactionType.values);
  static JsonTypeConverter2<RecordStatus, String, String>
  $converterrecordStatus = const EnumNameConverter<RecordStatus>(
    RecordStatus.values,
  );
  static JsonTypeConverter2<DedupFlag, String, String> $converterduplicateFlag =
      const EnumNameConverter<DedupFlag>(DedupFlag.values);
  static JsonTypeConverter2<ReconciliationStatus, String, String>
  $converterreconciliationStatus =
      const EnumNameConverter<ReconciliationStatus>(
        ReconciliationStatus.values,
      );
  static JsonTypeConverter2<ReconciliationStatus?, String?, String?>
  $converterreconciliationStatusn = JsonTypeConverter2.asNullable(
    $converterreconciliationStatus,
  );
  static JsonTypeConverter2<PairKind, String, String> $converterpairKind =
      const EnumNameConverter<PairKind>(PairKind.values);
  static JsonTypeConverter2<PairKind?, String?, String?> $converterpairKindn =
      JsonTypeConverter2.asNullable($converterpairKind);
}

class TransactionRow extends DataClass implements Insertable<TransactionRow> {
  final String id;
  final String accountId;
  final String? statementId;

  /// Nulo = manual lançado fora do recebimento.
  final String? batchId;
  final TransactionOrigin origin;
  final DateTime purchaseDate;

  /// R1: mês de competência, calculado ao gravar.
  final YearMonth competence;

  /// R6.1: texto como veio do banco; nulo no manual.
  final String? originalDescription;
  final String cleanDescription;
  final int amountCents;
  final TransactionType type;
  final String? categoryId;

  /// R2.2.
  final bool ownTransfer;
  final String? installmentGroupId;
  final int? installmentNumber;
  final int? installmentTotal;
  final String? originalCurrency;
  final int? originalAmountCents;
  final RecordStatus recordStatus;

  /// Revisão do lote (marcar ou desmarcar o importado).
  final bool includedInBatch;
  final DedupFlag duplicateFlag;
  final String? duplicateOfId;

  /// Só manuais (R9.4, R11).
  final ReconciliationStatus? reconciliationStatus;

  /// No manual conciliado: o importado que o substituiu. No importado: o
  /// manual que ele absorveu.
  final String? reconciledWithId;
  final PairKind? pairKind;

  /// Só no importado em staging: o usuário separou o par no resultado do
  /// recebimento. O vínculo fica para o alternador "Unir" e é desfeito ao
  /// confirmar o lote.
  final bool pairDeclined;

  /// R5.2.
  final String? dedupHash;
  final String? note;

  /// R19.1: soma das partes de outras pessoas, com o sinal do lançamento.
  /// Quem calcula é o `PeopleRepository`, junto com as partes.
  final int othersCents;

  /// R19.5: a marcação de "só esta" não passa para as parcelas seguintes.
  final bool sharesOneOff;
  final DateTime createdAt;
  const TransactionRow({
    required this.id,
    required this.accountId,
    this.statementId,
    this.batchId,
    required this.origin,
    required this.purchaseDate,
    required this.competence,
    this.originalDescription,
    required this.cleanDescription,
    required this.amountCents,
    required this.type,
    this.categoryId,
    required this.ownTransfer,
    this.installmentGroupId,
    this.installmentNumber,
    this.installmentTotal,
    this.originalCurrency,
    this.originalAmountCents,
    required this.recordStatus,
    required this.includedInBatch,
    required this.duplicateFlag,
    this.duplicateOfId,
    this.reconciliationStatus,
    this.reconciledWithId,
    this.pairKind,
    required this.pairDeclined,
    this.dedupHash,
    this.note,
    required this.othersCents,
    required this.sharesOneOff,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    if (!nullToAbsent || statementId != null) {
      map['statement_id'] = Variable<String>(statementId);
    }
    if (!nullToAbsent || batchId != null) {
      map['batch_id'] = Variable<String>(batchId);
    }
    {
      map['origin'] = Variable<String>(
        $TransactionsTable.$converterorigin.toSql(origin),
      );
    }
    map['purchase_date'] = Variable<DateTime>(purchaseDate);
    {
      map['competence'] = Variable<int>(
        $TransactionsTable.$convertercompetence.toSql(competence),
      );
    }
    if (!nullToAbsent || originalDescription != null) {
      map['original_description'] = Variable<String>(originalDescription);
    }
    map['clean_description'] = Variable<String>(cleanDescription);
    map['amount_cents'] = Variable<int>(amountCents);
    {
      map['type'] = Variable<String>(
        $TransactionsTable.$convertertype.toSql(type),
      );
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['own_transfer'] = Variable<bool>(ownTransfer);
    if (!nullToAbsent || installmentGroupId != null) {
      map['installment_group_id'] = Variable<String>(installmentGroupId);
    }
    if (!nullToAbsent || installmentNumber != null) {
      map['installment_number'] = Variable<int>(installmentNumber);
    }
    if (!nullToAbsent || installmentTotal != null) {
      map['installment_total'] = Variable<int>(installmentTotal);
    }
    if (!nullToAbsent || originalCurrency != null) {
      map['original_currency'] = Variable<String>(originalCurrency);
    }
    if (!nullToAbsent || originalAmountCents != null) {
      map['original_amount_cents'] = Variable<int>(originalAmountCents);
    }
    {
      map['record_status'] = Variable<String>(
        $TransactionsTable.$converterrecordStatus.toSql(recordStatus),
      );
    }
    map['included_in_batch'] = Variable<bool>(includedInBatch);
    {
      map['duplicate_flag'] = Variable<String>(
        $TransactionsTable.$converterduplicateFlag.toSql(duplicateFlag),
      );
    }
    if (!nullToAbsent || duplicateOfId != null) {
      map['duplicate_of_id'] = Variable<String>(duplicateOfId);
    }
    if (!nullToAbsent || reconciliationStatus != null) {
      map['reconciliation_status'] = Variable<String>(
        $TransactionsTable.$converterreconciliationStatusn.toSql(
          reconciliationStatus,
        ),
      );
    }
    if (!nullToAbsent || reconciledWithId != null) {
      map['reconciled_with_id'] = Variable<String>(reconciledWithId);
    }
    if (!nullToAbsent || pairKind != null) {
      map['pair_kind'] = Variable<String>(
        $TransactionsTable.$converterpairKindn.toSql(pairKind),
      );
    }
    map['pair_declined'] = Variable<bool>(pairDeclined);
    if (!nullToAbsent || dedupHash != null) {
      map['dedup_hash'] = Variable<String>(dedupHash);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['others_cents'] = Variable<int>(othersCents);
    map['shares_one_off'] = Variable<bool>(sharesOneOff);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      statementId: statementId == null && nullToAbsent
          ? const Value.absent()
          : Value(statementId),
      batchId: batchId == null && nullToAbsent
          ? const Value.absent()
          : Value(batchId),
      origin: Value(origin),
      purchaseDate: Value(purchaseDate),
      competence: Value(competence),
      originalDescription: originalDescription == null && nullToAbsent
          ? const Value.absent()
          : Value(originalDescription),
      cleanDescription: Value(cleanDescription),
      amountCents: Value(amountCents),
      type: Value(type),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      ownTransfer: Value(ownTransfer),
      installmentGroupId: installmentGroupId == null && nullToAbsent
          ? const Value.absent()
          : Value(installmentGroupId),
      installmentNumber: installmentNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(installmentNumber),
      installmentTotal: installmentTotal == null && nullToAbsent
          ? const Value.absent()
          : Value(installmentTotal),
      originalCurrency: originalCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(originalCurrency),
      originalAmountCents: originalAmountCents == null && nullToAbsent
          ? const Value.absent()
          : Value(originalAmountCents),
      recordStatus: Value(recordStatus),
      includedInBatch: Value(includedInBatch),
      duplicateFlag: Value(duplicateFlag),
      duplicateOfId: duplicateOfId == null && nullToAbsent
          ? const Value.absent()
          : Value(duplicateOfId),
      reconciliationStatus: reconciliationStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(reconciliationStatus),
      reconciledWithId: reconciledWithId == null && nullToAbsent
          ? const Value.absent()
          : Value(reconciledWithId),
      pairKind: pairKind == null && nullToAbsent
          ? const Value.absent()
          : Value(pairKind),
      pairDeclined: Value(pairDeclined),
      dedupHash: dedupHash == null && nullToAbsent
          ? const Value.absent()
          : Value(dedupHash),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      othersCents: Value(othersCents),
      sharesOneOff: Value(sharesOneOff),
      createdAt: Value(createdAt),
    );
  }

  factory TransactionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      statementId: serializer.fromJson<String?>(json['statementId']),
      batchId: serializer.fromJson<String?>(json['batchId']),
      origin: $TransactionsTable.$converterorigin.fromJson(
        serializer.fromJson<String>(json['origin']),
      ),
      purchaseDate: serializer.fromJson<DateTime>(json['purchaseDate']),
      competence: serializer.fromJson<YearMonth>(json['competence']),
      originalDescription: serializer.fromJson<String?>(
        json['originalDescription'],
      ),
      cleanDescription: serializer.fromJson<String>(json['cleanDescription']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      type: $TransactionsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      ownTransfer: serializer.fromJson<bool>(json['ownTransfer']),
      installmentGroupId: serializer.fromJson<String?>(
        json['installmentGroupId'],
      ),
      installmentNumber: serializer.fromJson<int?>(json['installmentNumber']),
      installmentTotal: serializer.fromJson<int?>(json['installmentTotal']),
      originalCurrency: serializer.fromJson<String?>(json['originalCurrency']),
      originalAmountCents: serializer.fromJson<int?>(
        json['originalAmountCents'],
      ),
      recordStatus: $TransactionsTable.$converterrecordStatus.fromJson(
        serializer.fromJson<String>(json['recordStatus']),
      ),
      includedInBatch: serializer.fromJson<bool>(json['includedInBatch']),
      duplicateFlag: $TransactionsTable.$converterduplicateFlag.fromJson(
        serializer.fromJson<String>(json['duplicateFlag']),
      ),
      duplicateOfId: serializer.fromJson<String?>(json['duplicateOfId']),
      reconciliationStatus: $TransactionsTable.$converterreconciliationStatusn
          .fromJson(serializer.fromJson<String?>(json['reconciliationStatus'])),
      reconciledWithId: serializer.fromJson<String?>(json['reconciledWithId']),
      pairKind: $TransactionsTable.$converterpairKindn.fromJson(
        serializer.fromJson<String?>(json['pairKind']),
      ),
      pairDeclined: serializer.fromJson<bool>(json['pairDeclined']),
      dedupHash: serializer.fromJson<String?>(json['dedupHash']),
      note: serializer.fromJson<String?>(json['note']),
      othersCents: serializer.fromJson<int>(json['othersCents']),
      sharesOneOff: serializer.fromJson<bool>(json['sharesOneOff']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'statementId': serializer.toJson<String?>(statementId),
      'batchId': serializer.toJson<String?>(batchId),
      'origin': serializer.toJson<String>(
        $TransactionsTable.$converterorigin.toJson(origin),
      ),
      'purchaseDate': serializer.toJson<DateTime>(purchaseDate),
      'competence': serializer.toJson<YearMonth>(competence),
      'originalDescription': serializer.toJson<String?>(originalDescription),
      'cleanDescription': serializer.toJson<String>(cleanDescription),
      'amountCents': serializer.toJson<int>(amountCents),
      'type': serializer.toJson<String>(
        $TransactionsTable.$convertertype.toJson(type),
      ),
      'categoryId': serializer.toJson<String?>(categoryId),
      'ownTransfer': serializer.toJson<bool>(ownTransfer),
      'installmentGroupId': serializer.toJson<String?>(installmentGroupId),
      'installmentNumber': serializer.toJson<int?>(installmentNumber),
      'installmentTotal': serializer.toJson<int?>(installmentTotal),
      'originalCurrency': serializer.toJson<String?>(originalCurrency),
      'originalAmountCents': serializer.toJson<int?>(originalAmountCents),
      'recordStatus': serializer.toJson<String>(
        $TransactionsTable.$converterrecordStatus.toJson(recordStatus),
      ),
      'includedInBatch': serializer.toJson<bool>(includedInBatch),
      'duplicateFlag': serializer.toJson<String>(
        $TransactionsTable.$converterduplicateFlag.toJson(duplicateFlag),
      ),
      'duplicateOfId': serializer.toJson<String?>(duplicateOfId),
      'reconciliationStatus': serializer.toJson<String?>(
        $TransactionsTable.$converterreconciliationStatusn.toJson(
          reconciliationStatus,
        ),
      ),
      'reconciledWithId': serializer.toJson<String?>(reconciledWithId),
      'pairKind': serializer.toJson<String?>(
        $TransactionsTable.$converterpairKindn.toJson(pairKind),
      ),
      'pairDeclined': serializer.toJson<bool>(pairDeclined),
      'dedupHash': serializer.toJson<String?>(dedupHash),
      'note': serializer.toJson<String?>(note),
      'othersCents': serializer.toJson<int>(othersCents),
      'sharesOneOff': serializer.toJson<bool>(sharesOneOff),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  TransactionRow copyWith({
    String? id,
    String? accountId,
    Value<String?> statementId = const Value.absent(),
    Value<String?> batchId = const Value.absent(),
    TransactionOrigin? origin,
    DateTime? purchaseDate,
    YearMonth? competence,
    Value<String?> originalDescription = const Value.absent(),
    String? cleanDescription,
    int? amountCents,
    TransactionType? type,
    Value<String?> categoryId = const Value.absent(),
    bool? ownTransfer,
    Value<String?> installmentGroupId = const Value.absent(),
    Value<int?> installmentNumber = const Value.absent(),
    Value<int?> installmentTotal = const Value.absent(),
    Value<String?> originalCurrency = const Value.absent(),
    Value<int?> originalAmountCents = const Value.absent(),
    RecordStatus? recordStatus,
    bool? includedInBatch,
    DedupFlag? duplicateFlag,
    Value<String?> duplicateOfId = const Value.absent(),
    Value<ReconciliationStatus?> reconciliationStatus = const Value.absent(),
    Value<String?> reconciledWithId = const Value.absent(),
    Value<PairKind?> pairKind = const Value.absent(),
    bool? pairDeclined,
    Value<String?> dedupHash = const Value.absent(),
    Value<String?> note = const Value.absent(),
    int? othersCents,
    bool? sharesOneOff,
    DateTime? createdAt,
  }) => TransactionRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    statementId: statementId.present ? statementId.value : this.statementId,
    batchId: batchId.present ? batchId.value : this.batchId,
    origin: origin ?? this.origin,
    purchaseDate: purchaseDate ?? this.purchaseDate,
    competence: competence ?? this.competence,
    originalDescription: originalDescription.present
        ? originalDescription.value
        : this.originalDescription,
    cleanDescription: cleanDescription ?? this.cleanDescription,
    amountCents: amountCents ?? this.amountCents,
    type: type ?? this.type,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    ownTransfer: ownTransfer ?? this.ownTransfer,
    installmentGroupId: installmentGroupId.present
        ? installmentGroupId.value
        : this.installmentGroupId,
    installmentNumber: installmentNumber.present
        ? installmentNumber.value
        : this.installmentNumber,
    installmentTotal: installmentTotal.present
        ? installmentTotal.value
        : this.installmentTotal,
    originalCurrency: originalCurrency.present
        ? originalCurrency.value
        : this.originalCurrency,
    originalAmountCents: originalAmountCents.present
        ? originalAmountCents.value
        : this.originalAmountCents,
    recordStatus: recordStatus ?? this.recordStatus,
    includedInBatch: includedInBatch ?? this.includedInBatch,
    duplicateFlag: duplicateFlag ?? this.duplicateFlag,
    duplicateOfId: duplicateOfId.present
        ? duplicateOfId.value
        : this.duplicateOfId,
    reconciliationStatus: reconciliationStatus.present
        ? reconciliationStatus.value
        : this.reconciliationStatus,
    reconciledWithId: reconciledWithId.present
        ? reconciledWithId.value
        : this.reconciledWithId,
    pairKind: pairKind.present ? pairKind.value : this.pairKind,
    pairDeclined: pairDeclined ?? this.pairDeclined,
    dedupHash: dedupHash.present ? dedupHash.value : this.dedupHash,
    note: note.present ? note.value : this.note,
    othersCents: othersCents ?? this.othersCents,
    sharesOneOff: sharesOneOff ?? this.sharesOneOff,
    createdAt: createdAt ?? this.createdAt,
  );
  TransactionRow copyWithCompanion(TransactionsCompanion data) {
    return TransactionRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      statementId: data.statementId.present
          ? data.statementId.value
          : this.statementId,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      origin: data.origin.present ? data.origin.value : this.origin,
      purchaseDate: data.purchaseDate.present
          ? data.purchaseDate.value
          : this.purchaseDate,
      competence: data.competence.present
          ? data.competence.value
          : this.competence,
      originalDescription: data.originalDescription.present
          ? data.originalDescription.value
          : this.originalDescription,
      cleanDescription: data.cleanDescription.present
          ? data.cleanDescription.value
          : this.cleanDescription,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      type: data.type.present ? data.type.value : this.type,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      ownTransfer: data.ownTransfer.present
          ? data.ownTransfer.value
          : this.ownTransfer,
      installmentGroupId: data.installmentGroupId.present
          ? data.installmentGroupId.value
          : this.installmentGroupId,
      installmentNumber: data.installmentNumber.present
          ? data.installmentNumber.value
          : this.installmentNumber,
      installmentTotal: data.installmentTotal.present
          ? data.installmentTotal.value
          : this.installmentTotal,
      originalCurrency: data.originalCurrency.present
          ? data.originalCurrency.value
          : this.originalCurrency,
      originalAmountCents: data.originalAmountCents.present
          ? data.originalAmountCents.value
          : this.originalAmountCents,
      recordStatus: data.recordStatus.present
          ? data.recordStatus.value
          : this.recordStatus,
      includedInBatch: data.includedInBatch.present
          ? data.includedInBatch.value
          : this.includedInBatch,
      duplicateFlag: data.duplicateFlag.present
          ? data.duplicateFlag.value
          : this.duplicateFlag,
      duplicateOfId: data.duplicateOfId.present
          ? data.duplicateOfId.value
          : this.duplicateOfId,
      reconciliationStatus: data.reconciliationStatus.present
          ? data.reconciliationStatus.value
          : this.reconciliationStatus,
      reconciledWithId: data.reconciledWithId.present
          ? data.reconciledWithId.value
          : this.reconciledWithId,
      pairKind: data.pairKind.present ? data.pairKind.value : this.pairKind,
      pairDeclined: data.pairDeclined.present
          ? data.pairDeclined.value
          : this.pairDeclined,
      dedupHash: data.dedupHash.present ? data.dedupHash.value : this.dedupHash,
      note: data.note.present ? data.note.value : this.note,
      othersCents: data.othersCents.present
          ? data.othersCents.value
          : this.othersCents,
      sharesOneOff: data.sharesOneOff.present
          ? data.sharesOneOff.value
          : this.sharesOneOff,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('statementId: $statementId, ')
          ..write('batchId: $batchId, ')
          ..write('origin: $origin, ')
          ..write('purchaseDate: $purchaseDate, ')
          ..write('competence: $competence, ')
          ..write('originalDescription: $originalDescription, ')
          ..write('cleanDescription: $cleanDescription, ')
          ..write('amountCents: $amountCents, ')
          ..write('type: $type, ')
          ..write('categoryId: $categoryId, ')
          ..write('ownTransfer: $ownTransfer, ')
          ..write('installmentGroupId: $installmentGroupId, ')
          ..write('installmentNumber: $installmentNumber, ')
          ..write('installmentTotal: $installmentTotal, ')
          ..write('originalCurrency: $originalCurrency, ')
          ..write('originalAmountCents: $originalAmountCents, ')
          ..write('recordStatus: $recordStatus, ')
          ..write('includedInBatch: $includedInBatch, ')
          ..write('duplicateFlag: $duplicateFlag, ')
          ..write('duplicateOfId: $duplicateOfId, ')
          ..write('reconciliationStatus: $reconciliationStatus, ')
          ..write('reconciledWithId: $reconciledWithId, ')
          ..write('pairKind: $pairKind, ')
          ..write('pairDeclined: $pairDeclined, ')
          ..write('dedupHash: $dedupHash, ')
          ..write('note: $note, ')
          ..write('othersCents: $othersCents, ')
          ..write('sharesOneOff: $sharesOneOff, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    accountId,
    statementId,
    batchId,
    origin,
    purchaseDate,
    competence,
    originalDescription,
    cleanDescription,
    amountCents,
    type,
    categoryId,
    ownTransfer,
    installmentGroupId,
    installmentNumber,
    installmentTotal,
    originalCurrency,
    originalAmountCents,
    recordStatus,
    includedInBatch,
    duplicateFlag,
    duplicateOfId,
    reconciliationStatus,
    reconciledWithId,
    pairKind,
    pairDeclined,
    dedupHash,
    note,
    othersCents,
    sharesOneOff,
    createdAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.statementId == this.statementId &&
          other.batchId == this.batchId &&
          other.origin == this.origin &&
          other.purchaseDate == this.purchaseDate &&
          other.competence == this.competence &&
          other.originalDescription == this.originalDescription &&
          other.cleanDescription == this.cleanDescription &&
          other.amountCents == this.amountCents &&
          other.type == this.type &&
          other.categoryId == this.categoryId &&
          other.ownTransfer == this.ownTransfer &&
          other.installmentGroupId == this.installmentGroupId &&
          other.installmentNumber == this.installmentNumber &&
          other.installmentTotal == this.installmentTotal &&
          other.originalCurrency == this.originalCurrency &&
          other.originalAmountCents == this.originalAmountCents &&
          other.recordStatus == this.recordStatus &&
          other.includedInBatch == this.includedInBatch &&
          other.duplicateFlag == this.duplicateFlag &&
          other.duplicateOfId == this.duplicateOfId &&
          other.reconciliationStatus == this.reconciliationStatus &&
          other.reconciledWithId == this.reconciledWithId &&
          other.pairKind == this.pairKind &&
          other.pairDeclined == this.pairDeclined &&
          other.dedupHash == this.dedupHash &&
          other.note == this.note &&
          other.othersCents == this.othersCents &&
          other.sharesOneOff == this.sharesOneOff &&
          other.createdAt == this.createdAt);
}

class TransactionsCompanion extends UpdateCompanion<TransactionRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String?> statementId;
  final Value<String?> batchId;
  final Value<TransactionOrigin> origin;
  final Value<DateTime> purchaseDate;
  final Value<YearMonth> competence;
  final Value<String?> originalDescription;
  final Value<String> cleanDescription;
  final Value<int> amountCents;
  final Value<TransactionType> type;
  final Value<String?> categoryId;
  final Value<bool> ownTransfer;
  final Value<String?> installmentGroupId;
  final Value<int?> installmentNumber;
  final Value<int?> installmentTotal;
  final Value<String?> originalCurrency;
  final Value<int?> originalAmountCents;
  final Value<RecordStatus> recordStatus;
  final Value<bool> includedInBatch;
  final Value<DedupFlag> duplicateFlag;
  final Value<String?> duplicateOfId;
  final Value<ReconciliationStatus?> reconciliationStatus;
  final Value<String?> reconciledWithId;
  final Value<PairKind?> pairKind;
  final Value<bool> pairDeclined;
  final Value<String?> dedupHash;
  final Value<String?> note;
  final Value<int> othersCents;
  final Value<bool> sharesOneOff;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.statementId = const Value.absent(),
    this.batchId = const Value.absent(),
    this.origin = const Value.absent(),
    this.purchaseDate = const Value.absent(),
    this.competence = const Value.absent(),
    this.originalDescription = const Value.absent(),
    this.cleanDescription = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.type = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.ownTransfer = const Value.absent(),
    this.installmentGroupId = const Value.absent(),
    this.installmentNumber = const Value.absent(),
    this.installmentTotal = const Value.absent(),
    this.originalCurrency = const Value.absent(),
    this.originalAmountCents = const Value.absent(),
    this.recordStatus = const Value.absent(),
    this.includedInBatch = const Value.absent(),
    this.duplicateFlag = const Value.absent(),
    this.duplicateOfId = const Value.absent(),
    this.reconciliationStatus = const Value.absent(),
    this.reconciledWithId = const Value.absent(),
    this.pairKind = const Value.absent(),
    this.pairDeclined = const Value.absent(),
    this.dedupHash = const Value.absent(),
    this.note = const Value.absent(),
    this.othersCents = const Value.absent(),
    this.sharesOneOff = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    required String accountId,
    this.statementId = const Value.absent(),
    this.batchId = const Value.absent(),
    required TransactionOrigin origin,
    required DateTime purchaseDate,
    required YearMonth competence,
    this.originalDescription = const Value.absent(),
    required String cleanDescription,
    required int amountCents,
    required TransactionType type,
    this.categoryId = const Value.absent(),
    this.ownTransfer = const Value.absent(),
    this.installmentGroupId = const Value.absent(),
    this.installmentNumber = const Value.absent(),
    this.installmentTotal = const Value.absent(),
    this.originalCurrency = const Value.absent(),
    this.originalAmountCents = const Value.absent(),
    required RecordStatus recordStatus,
    this.includedInBatch = const Value.absent(),
    this.duplicateFlag = const Value.absent(),
    this.duplicateOfId = const Value.absent(),
    this.reconciliationStatus = const Value.absent(),
    this.reconciledWithId = const Value.absent(),
    this.pairKind = const Value.absent(),
    this.pairDeclined = const Value.absent(),
    this.dedupHash = const Value.absent(),
    this.note = const Value.absent(),
    this.othersCents = const Value.absent(),
    this.sharesOneOff = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       origin = Value(origin),
       purchaseDate = Value(purchaseDate),
       competence = Value(competence),
       cleanDescription = Value(cleanDescription),
       amountCents = Value(amountCents),
       type = Value(type),
       recordStatus = Value(recordStatus),
       createdAt = Value(createdAt);
  static Insertable<TransactionRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? statementId,
    Expression<String>? batchId,
    Expression<String>? origin,
    Expression<DateTime>? purchaseDate,
    Expression<int>? competence,
    Expression<String>? originalDescription,
    Expression<String>? cleanDescription,
    Expression<int>? amountCents,
    Expression<String>? type,
    Expression<String>? categoryId,
    Expression<bool>? ownTransfer,
    Expression<String>? installmentGroupId,
    Expression<int>? installmentNumber,
    Expression<int>? installmentTotal,
    Expression<String>? originalCurrency,
    Expression<int>? originalAmountCents,
    Expression<String>? recordStatus,
    Expression<bool>? includedInBatch,
    Expression<String>? duplicateFlag,
    Expression<String>? duplicateOfId,
    Expression<String>? reconciliationStatus,
    Expression<String>? reconciledWithId,
    Expression<String>? pairKind,
    Expression<bool>? pairDeclined,
    Expression<String>? dedupHash,
    Expression<String>? note,
    Expression<int>? othersCents,
    Expression<bool>? sharesOneOff,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (statementId != null) 'statement_id': statementId,
      if (batchId != null) 'batch_id': batchId,
      if (origin != null) 'origin': origin,
      if (purchaseDate != null) 'purchase_date': purchaseDate,
      if (competence != null) 'competence': competence,
      if (originalDescription != null)
        'original_description': originalDescription,
      if (cleanDescription != null) 'clean_description': cleanDescription,
      if (amountCents != null) 'amount_cents': amountCents,
      if (type != null) 'type': type,
      if (categoryId != null) 'category_id': categoryId,
      if (ownTransfer != null) 'own_transfer': ownTransfer,
      if (installmentGroupId != null)
        'installment_group_id': installmentGroupId,
      if (installmentNumber != null) 'installment_number': installmentNumber,
      if (installmentTotal != null) 'installment_total': installmentTotal,
      if (originalCurrency != null) 'original_currency': originalCurrency,
      if (originalAmountCents != null)
        'original_amount_cents': originalAmountCents,
      if (recordStatus != null) 'record_status': recordStatus,
      if (includedInBatch != null) 'included_in_batch': includedInBatch,
      if (duplicateFlag != null) 'duplicate_flag': duplicateFlag,
      if (duplicateOfId != null) 'duplicate_of_id': duplicateOfId,
      if (reconciliationStatus != null)
        'reconciliation_status': reconciliationStatus,
      if (reconciledWithId != null) 'reconciled_with_id': reconciledWithId,
      if (pairKind != null) 'pair_kind': pairKind,
      if (pairDeclined != null) 'pair_declined': pairDeclined,
      if (dedupHash != null) 'dedup_hash': dedupHash,
      if (note != null) 'note': note,
      if (othersCents != null) 'others_cents': othersCents,
      if (sharesOneOff != null) 'shares_one_off': sharesOneOff,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String?>? statementId,
    Value<String?>? batchId,
    Value<TransactionOrigin>? origin,
    Value<DateTime>? purchaseDate,
    Value<YearMonth>? competence,
    Value<String?>? originalDescription,
    Value<String>? cleanDescription,
    Value<int>? amountCents,
    Value<TransactionType>? type,
    Value<String?>? categoryId,
    Value<bool>? ownTransfer,
    Value<String?>? installmentGroupId,
    Value<int?>? installmentNumber,
    Value<int?>? installmentTotal,
    Value<String?>? originalCurrency,
    Value<int?>? originalAmountCents,
    Value<RecordStatus>? recordStatus,
    Value<bool>? includedInBatch,
    Value<DedupFlag>? duplicateFlag,
    Value<String?>? duplicateOfId,
    Value<ReconciliationStatus?>? reconciliationStatus,
    Value<String?>? reconciledWithId,
    Value<PairKind?>? pairKind,
    Value<bool>? pairDeclined,
    Value<String?>? dedupHash,
    Value<String?>? note,
    Value<int>? othersCents,
    Value<bool>? sharesOneOff,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      statementId: statementId ?? this.statementId,
      batchId: batchId ?? this.batchId,
      origin: origin ?? this.origin,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      competence: competence ?? this.competence,
      originalDescription: originalDescription ?? this.originalDescription,
      cleanDescription: cleanDescription ?? this.cleanDescription,
      amountCents: amountCents ?? this.amountCents,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      ownTransfer: ownTransfer ?? this.ownTransfer,
      installmentGroupId: installmentGroupId ?? this.installmentGroupId,
      installmentNumber: installmentNumber ?? this.installmentNumber,
      installmentTotal: installmentTotal ?? this.installmentTotal,
      originalCurrency: originalCurrency ?? this.originalCurrency,
      originalAmountCents: originalAmountCents ?? this.originalAmountCents,
      recordStatus: recordStatus ?? this.recordStatus,
      includedInBatch: includedInBatch ?? this.includedInBatch,
      duplicateFlag: duplicateFlag ?? this.duplicateFlag,
      duplicateOfId: duplicateOfId ?? this.duplicateOfId,
      reconciliationStatus: reconciliationStatus ?? this.reconciliationStatus,
      reconciledWithId: reconciledWithId ?? this.reconciledWithId,
      pairKind: pairKind ?? this.pairKind,
      pairDeclined: pairDeclined ?? this.pairDeclined,
      dedupHash: dedupHash ?? this.dedupHash,
      note: note ?? this.note,
      othersCents: othersCents ?? this.othersCents,
      sharesOneOff: sharesOneOff ?? this.sharesOneOff,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (statementId.present) {
      map['statement_id'] = Variable<String>(statementId.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<String>(batchId.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(
        $TransactionsTable.$converterorigin.toSql(origin.value),
      );
    }
    if (purchaseDate.present) {
      map['purchase_date'] = Variable<DateTime>(purchaseDate.value);
    }
    if (competence.present) {
      map['competence'] = Variable<int>(
        $TransactionsTable.$convertercompetence.toSql(competence.value),
      );
    }
    if (originalDescription.present) {
      map['original_description'] = Variable<String>(originalDescription.value);
    }
    if (cleanDescription.present) {
      map['clean_description'] = Variable<String>(cleanDescription.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $TransactionsTable.$convertertype.toSql(type.value),
      );
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (ownTransfer.present) {
      map['own_transfer'] = Variable<bool>(ownTransfer.value);
    }
    if (installmentGroupId.present) {
      map['installment_group_id'] = Variable<String>(installmentGroupId.value);
    }
    if (installmentNumber.present) {
      map['installment_number'] = Variable<int>(installmentNumber.value);
    }
    if (installmentTotal.present) {
      map['installment_total'] = Variable<int>(installmentTotal.value);
    }
    if (originalCurrency.present) {
      map['original_currency'] = Variable<String>(originalCurrency.value);
    }
    if (originalAmountCents.present) {
      map['original_amount_cents'] = Variable<int>(originalAmountCents.value);
    }
    if (recordStatus.present) {
      map['record_status'] = Variable<String>(
        $TransactionsTable.$converterrecordStatus.toSql(recordStatus.value),
      );
    }
    if (includedInBatch.present) {
      map['included_in_batch'] = Variable<bool>(includedInBatch.value);
    }
    if (duplicateFlag.present) {
      map['duplicate_flag'] = Variable<String>(
        $TransactionsTable.$converterduplicateFlag.toSql(duplicateFlag.value),
      );
    }
    if (duplicateOfId.present) {
      map['duplicate_of_id'] = Variable<String>(duplicateOfId.value);
    }
    if (reconciliationStatus.present) {
      map['reconciliation_status'] = Variable<String>(
        $TransactionsTable.$converterreconciliationStatusn.toSql(
          reconciliationStatus.value,
        ),
      );
    }
    if (reconciledWithId.present) {
      map['reconciled_with_id'] = Variable<String>(reconciledWithId.value);
    }
    if (pairKind.present) {
      map['pair_kind'] = Variable<String>(
        $TransactionsTable.$converterpairKindn.toSql(pairKind.value),
      );
    }
    if (pairDeclined.present) {
      map['pair_declined'] = Variable<bool>(pairDeclined.value);
    }
    if (dedupHash.present) {
      map['dedup_hash'] = Variable<String>(dedupHash.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (othersCents.present) {
      map['others_cents'] = Variable<int>(othersCents.value);
    }
    if (sharesOneOff.present) {
      map['shares_one_off'] = Variable<bool>(sharesOneOff.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('statementId: $statementId, ')
          ..write('batchId: $batchId, ')
          ..write('origin: $origin, ')
          ..write('purchaseDate: $purchaseDate, ')
          ..write('competence: $competence, ')
          ..write('originalDescription: $originalDescription, ')
          ..write('cleanDescription: $cleanDescription, ')
          ..write('amountCents: $amountCents, ')
          ..write('type: $type, ')
          ..write('categoryId: $categoryId, ')
          ..write('ownTransfer: $ownTransfer, ')
          ..write('installmentGroupId: $installmentGroupId, ')
          ..write('installmentNumber: $installmentNumber, ')
          ..write('installmentTotal: $installmentTotal, ')
          ..write('originalCurrency: $originalCurrency, ')
          ..write('originalAmountCents: $originalAmountCents, ')
          ..write('recordStatus: $recordStatus, ')
          ..write('includedInBatch: $includedInBatch, ')
          ..write('duplicateFlag: $duplicateFlag, ')
          ..write('duplicateOfId: $duplicateOfId, ')
          ..write('reconciliationStatus: $reconciliationStatus, ')
          ..write('reconciledWithId: $reconciledWithId, ')
          ..write('pairKind: $pairKind, ')
          ..write('pairDeclined: $pairDeclined, ')
          ..write('dedupHash: $dedupHash, ')
          ..write('note: $note, ')
          ..write('othersCents: $othersCents, ')
          ..write('sharesOneOff: $sharesOneOff, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeopleTable extends People with TableInfo<$PeopleTable, PersonRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeopleTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, archived, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'people';
  @override
  VerificationContext validateIntegrity(
    Insertable<PersonRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PersonRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PersonRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PeopleTable createAlias(String alias) {
    return $PeopleTable(attachedDatabase, alias);
  }
}

class PersonRow extends DataClass implements Insertable<PersonRow> {
  final String id;
  final String name;
  final bool archived;
  final DateTime createdAt;
  const PersonRow({
    required this.id,
    required this.name,
    required this.archived,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['archived'] = Variable<bool>(archived);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PeopleCompanion toCompanion(bool nullToAbsent) {
    return PeopleCompanion(
      id: Value(id),
      name: Value(name),
      archived: Value(archived),
      createdAt: Value(createdAt),
    );
  }

  factory PersonRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PersonRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      archived: serializer.fromJson<bool>(json['archived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'archived': serializer.toJson<bool>(archived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PersonRow copyWith({
    String? id,
    String? name,
    bool? archived,
    DateTime? createdAt,
  }) => PersonRow(
    id: id ?? this.id,
    name: name ?? this.name,
    archived: archived ?? this.archived,
    createdAt: createdAt ?? this.createdAt,
  );
  PersonRow copyWithCompanion(PeopleCompanion data) {
    return PersonRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      archived: data.archived.present ? data.archived.value : this.archived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PersonRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('archived: $archived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, archived, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.archived == this.archived &&
          other.createdAt == this.createdAt);
}

class PeopleCompanion extends UpdateCompanion<PersonRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<bool> archived;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PeopleCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.archived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeopleCompanion.insert({
    required String id,
    required String name,
    this.archived = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<PersonRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<bool>? archived,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (archived != null) 'archived': archived,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeopleCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<bool>? archived,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return PeopleCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      archived: archived ?? this.archived,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeopleCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('archived: $archived, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionSharesTable extends TransactionShares
    with TableInfo<$TransactionSharesTable, TransactionShareRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionSharesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES people (id)',
    ),
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [transactionId, personId, amountCents];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_shares';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionShareRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    } else if (isInserting) {
      context.missing(_personIdMeta);
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {transactionId, personId};
  @override
  TransactionShareRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionShareRow(
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      )!,
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      )!,
    );
  }

  @override
  $TransactionSharesTable createAlias(String alias) {
    return $TransactionSharesTable(attachedDatabase, alias);
  }
}

class TransactionShareRow extends DataClass
    implements Insertable<TransactionShareRow> {
  final String transactionId;
  final String personId;
  final int amountCents;
  const TransactionShareRow({
    required this.transactionId,
    required this.personId,
    required this.amountCents,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['transaction_id'] = Variable<String>(transactionId);
    map['person_id'] = Variable<String>(personId);
    map['amount_cents'] = Variable<int>(amountCents);
    return map;
  }

  TransactionSharesCompanion toCompanion(bool nullToAbsent) {
    return TransactionSharesCompanion(
      transactionId: Value(transactionId),
      personId: Value(personId),
      amountCents: Value(amountCents),
    );
  }

  factory TransactionShareRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionShareRow(
      transactionId: serializer.fromJson<String>(json['transactionId']),
      personId: serializer.fromJson<String>(json['personId']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'transactionId': serializer.toJson<String>(transactionId),
      'personId': serializer.toJson<String>(personId),
      'amountCents': serializer.toJson<int>(amountCents),
    };
  }

  TransactionShareRow copyWith({
    String? transactionId,
    String? personId,
    int? amountCents,
  }) => TransactionShareRow(
    transactionId: transactionId ?? this.transactionId,
    personId: personId ?? this.personId,
    amountCents: amountCents ?? this.amountCents,
  );
  TransactionShareRow copyWithCompanion(TransactionSharesCompanion data) {
    return TransactionShareRow(
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      personId: data.personId.present ? data.personId.value : this.personId,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionShareRow(')
          ..write('transactionId: $transactionId, ')
          ..write('personId: $personId, ')
          ..write('amountCents: $amountCents')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(transactionId, personId, amountCents);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionShareRow &&
          other.transactionId == this.transactionId &&
          other.personId == this.personId &&
          other.amountCents == this.amountCents);
}

class TransactionSharesCompanion extends UpdateCompanion<TransactionShareRow> {
  final Value<String> transactionId;
  final Value<String> personId;
  final Value<int> amountCents;
  final Value<int> rowid;
  const TransactionSharesCompanion({
    this.transactionId = const Value.absent(),
    this.personId = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionSharesCompanion.insert({
    required String transactionId,
    required String personId,
    required int amountCents,
    this.rowid = const Value.absent(),
  }) : transactionId = Value(transactionId),
       personId = Value(personId),
       amountCents = Value(amountCents);
  static Insertable<TransactionShareRow> custom({
    Expression<String>? transactionId,
    Expression<String>? personId,
    Expression<int>? amountCents,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (transactionId != null) 'transaction_id': transactionId,
      if (personId != null) 'person_id': personId,
      if (amountCents != null) 'amount_cents': amountCents,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionSharesCompanion copyWith({
    Value<String>? transactionId,
    Value<String>? personId,
    Value<int>? amountCents,
    Value<int>? rowid,
  }) {
    return TransactionSharesCompanion(
      transactionId: transactionId ?? this.transactionId,
      personId: personId ?? this.personId,
      amountCents: amountCents ?? this.amountCents,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSharesCompanion(')
          ..write('transactionId: $transactionId, ')
          ..write('personId: $personId, ')
          ..write('amountCents: $amountCents, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MerchantRulesTable extends MerchantRules
    with TableInfo<$MerchantRulesTable, MerchantRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patternMeta = const VerificationMeta(
    'pattern',
  );
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
    'pattern',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RuleMatchType, String> matchType =
      GeneratedColumn<String>(
        'match_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RuleMatchType>($MerchantRulesTable.$convertermatchType);
  static const VerificationMeta _cleanNameMeta = const VerificationMeta(
    'cleanName',
  );
  @override
  late final GeneratedColumn<String> cleanName = GeneratedColumn<String>(
    'clean_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<RuleOrigin, String> origin =
      GeneratedColumn<String>(
        'origin',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RuleOrigin>($MerchantRulesTable.$converterorigin);
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pattern,
    matchType,
    cleanName,
    categoryId,
    origin,
    priority,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchant_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<MerchantRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('pattern')) {
      context.handle(
        _patternMeta,
        pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta),
      );
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    if (data.containsKey('clean_name')) {
      context.handle(
        _cleanNameMeta,
        cleanName.isAcceptableOrUnknown(data['clean_name']!, _cleanNameMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MerchantRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MerchantRuleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      pattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pattern'],
      )!,
      matchType: $MerchantRulesTable.$convertermatchType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}match_type'],
        )!,
      ),
      cleanName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clean_name'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      origin: $MerchantRulesTable.$converterorigin.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}origin'],
        )!,
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MerchantRulesTable createAlias(String alias) {
    return $MerchantRulesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RuleMatchType, String, String> $convertermatchType =
      const EnumNameConverter<RuleMatchType>(RuleMatchType.values);
  static JsonTypeConverter2<RuleOrigin, String, String> $converterorigin =
      const EnumNameConverter<RuleOrigin>(RuleOrigin.values);
}

class MerchantRuleRow extends DataClass implements Insertable<MerchantRuleRow> {
  final String id;
  final String pattern;
  final RuleMatchType matchType;
  final String? cleanName;
  final String? categoryId;

  /// Só `user` e `learned` são gravadas; as de sistema vêm do código.
  final RuleOrigin origin;
  final int priority;
  final DateTime createdAt;
  const MerchantRuleRow({
    required this.id,
    required this.pattern,
    required this.matchType,
    this.cleanName,
    this.categoryId,
    required this.origin,
    required this.priority,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['pattern'] = Variable<String>(pattern);
    {
      map['match_type'] = Variable<String>(
        $MerchantRulesTable.$convertermatchType.toSql(matchType),
      );
    }
    if (!nullToAbsent || cleanName != null) {
      map['clean_name'] = Variable<String>(cleanName);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    {
      map['origin'] = Variable<String>(
        $MerchantRulesTable.$converterorigin.toSql(origin),
      );
    }
    map['priority'] = Variable<int>(priority);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MerchantRulesCompanion toCompanion(bool nullToAbsent) {
    return MerchantRulesCompanion(
      id: Value(id),
      pattern: Value(pattern),
      matchType: Value(matchType),
      cleanName: cleanName == null && nullToAbsent
          ? const Value.absent()
          : Value(cleanName),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      origin: Value(origin),
      priority: Value(priority),
      createdAt: Value(createdAt),
    );
  }

  factory MerchantRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MerchantRuleRow(
      id: serializer.fromJson<String>(json['id']),
      pattern: serializer.fromJson<String>(json['pattern']),
      matchType: $MerchantRulesTable.$convertermatchType.fromJson(
        serializer.fromJson<String>(json['matchType']),
      ),
      cleanName: serializer.fromJson<String?>(json['cleanName']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      origin: $MerchantRulesTable.$converterorigin.fromJson(
        serializer.fromJson<String>(json['origin']),
      ),
      priority: serializer.fromJson<int>(json['priority']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'pattern': serializer.toJson<String>(pattern),
      'matchType': serializer.toJson<String>(
        $MerchantRulesTable.$convertermatchType.toJson(matchType),
      ),
      'cleanName': serializer.toJson<String?>(cleanName),
      'categoryId': serializer.toJson<String?>(categoryId),
      'origin': serializer.toJson<String>(
        $MerchantRulesTable.$converterorigin.toJson(origin),
      ),
      'priority': serializer.toJson<int>(priority),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MerchantRuleRow copyWith({
    String? id,
    String? pattern,
    RuleMatchType? matchType,
    Value<String?> cleanName = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    RuleOrigin? origin,
    int? priority,
    DateTime? createdAt,
  }) => MerchantRuleRow(
    id: id ?? this.id,
    pattern: pattern ?? this.pattern,
    matchType: matchType ?? this.matchType,
    cleanName: cleanName.present ? cleanName.value : this.cleanName,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    origin: origin ?? this.origin,
    priority: priority ?? this.priority,
    createdAt: createdAt ?? this.createdAt,
  );
  MerchantRuleRow copyWithCompanion(MerchantRulesCompanion data) {
    return MerchantRuleRow(
      id: data.id.present ? data.id.value : this.id,
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      matchType: data.matchType.present ? data.matchType.value : this.matchType,
      cleanName: data.cleanName.present ? data.cleanName.value : this.cleanName,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      origin: data.origin.present ? data.origin.value : this.origin,
      priority: data.priority.present ? data.priority.value : this.priority,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MerchantRuleRow(')
          ..write('id: $id, ')
          ..write('pattern: $pattern, ')
          ..write('matchType: $matchType, ')
          ..write('cleanName: $cleanName, ')
          ..write('categoryId: $categoryId, ')
          ..write('origin: $origin, ')
          ..write('priority: $priority, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pattern,
    matchType,
    cleanName,
    categoryId,
    origin,
    priority,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MerchantRuleRow &&
          other.id == this.id &&
          other.pattern == this.pattern &&
          other.matchType == this.matchType &&
          other.cleanName == this.cleanName &&
          other.categoryId == this.categoryId &&
          other.origin == this.origin &&
          other.priority == this.priority &&
          other.createdAt == this.createdAt);
}

class MerchantRulesCompanion extends UpdateCompanion<MerchantRuleRow> {
  final Value<String> id;
  final Value<String> pattern;
  final Value<RuleMatchType> matchType;
  final Value<String?> cleanName;
  final Value<String?> categoryId;
  final Value<RuleOrigin> origin;
  final Value<int> priority;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const MerchantRulesCompanion({
    this.id = const Value.absent(),
    this.pattern = const Value.absent(),
    this.matchType = const Value.absent(),
    this.cleanName = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.origin = const Value.absent(),
    this.priority = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MerchantRulesCompanion.insert({
    required String id,
    required String pattern,
    required RuleMatchType matchType,
    this.cleanName = const Value.absent(),
    this.categoryId = const Value.absent(),
    required RuleOrigin origin,
    this.priority = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       pattern = Value(pattern),
       matchType = Value(matchType),
       origin = Value(origin),
       createdAt = Value(createdAt);
  static Insertable<MerchantRuleRow> custom({
    Expression<String>? id,
    Expression<String>? pattern,
    Expression<String>? matchType,
    Expression<String>? cleanName,
    Expression<String>? categoryId,
    Expression<String>? origin,
    Expression<int>? priority,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pattern != null) 'pattern': pattern,
      if (matchType != null) 'match_type': matchType,
      if (cleanName != null) 'clean_name': cleanName,
      if (categoryId != null) 'category_id': categoryId,
      if (origin != null) 'origin': origin,
      if (priority != null) 'priority': priority,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MerchantRulesCompanion copyWith({
    Value<String>? id,
    Value<String>? pattern,
    Value<RuleMatchType>? matchType,
    Value<String?>? cleanName,
    Value<String?>? categoryId,
    Value<RuleOrigin>? origin,
    Value<int>? priority,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return MerchantRulesCompanion(
      id: id ?? this.id,
      pattern: pattern ?? this.pattern,
      matchType: matchType ?? this.matchType,
      cleanName: cleanName ?? this.cleanName,
      categoryId: categoryId ?? this.categoryId,
      origin: origin ?? this.origin,
      priority: priority ?? this.priority,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (matchType.present) {
      map['match_type'] = Variable<String>(
        $MerchantRulesTable.$convertermatchType.toSql(matchType.value),
      );
    }
    if (cleanName.present) {
      map['clean_name'] = Variable<String>(cleanName.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(
        $MerchantRulesTable.$converterorigin.toSql(origin.value),
      );
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantRulesCompanion(')
          ..write('id: $id, ')
          ..write('pattern: $pattern, ')
          ..write('matchType: $matchType, ')
          ..write('cleanName: $cleanName, ')
          ..write('categoryId: $categoryId, ')
          ..write('origin: $origin, ')
          ..write('priority: $priority, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetsTable extends Budgets with TableInfo<$BudgetsTable, BudgetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<BudgetKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BudgetKind>($BudgetsTable.$converterkind);
  static const VerificationMeta _basisPointsMeta = const VerificationMeta(
    'basisPoints',
  );
  @override
  late final GeneratedColumn<int> basisPoints = GeneratedColumn<int>(
    'basis_points',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<YearMonth, int> validFrom =
      GeneratedColumn<int>(
        'valid_from',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<YearMonth>($BudgetsTable.$convertervalidFrom);
  @override
  late final GeneratedColumnWithTypeConverter<YearMonth?, int> validUntil =
      GeneratedColumn<int>(
        'valid_until',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<YearMonth?>($BudgetsTable.$convertervalidUntiln);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    categoryId,
    kind,
    basisPoints,
    amountCents,
    validFrom,
    validUntil,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budgets';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('basis_points')) {
      context.handle(
        _basisPointsMeta,
        basisPoints.isAcceptableOrUnknown(
          data['basis_points']!,
          _basisPointsMeta,
        ),
      );
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BudgetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      kind: $BudgetsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      basisPoints: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}basis_points'],
      ),
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      ),
      validFrom: $BudgetsTable.$convertervalidFrom.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}valid_from'],
        )!,
      ),
      validUntil: $BudgetsTable.$convertervalidUntiln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}valid_until'],
        ),
      ),
    );
  }

  @override
  $BudgetsTable createAlias(String alias) {
    return $BudgetsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BudgetKind, String, String> $converterkind =
      const EnumNameConverter<BudgetKind>(BudgetKind.values);
  static TypeConverter<YearMonth, int> $convertervalidFrom =
      const YearMonthConverter();
  static TypeConverter<YearMonth, int> $convertervalidUntil =
      const YearMonthConverter();
  static TypeConverter<YearMonth?, int?> $convertervalidUntiln =
      NullAwareTypeConverter.wrap($convertervalidUntil);
}

class BudgetRow extends DataClass implements Insertable<BudgetRow> {
  final String id;
  final String categoryId;
  final BudgetKind kind;
  final int? basisPoints;
  final int? amountCents;
  final YearMonth validFrom;
  final YearMonth? validUntil;
  const BudgetRow({
    required this.id,
    required this.categoryId,
    required this.kind,
    this.basisPoints,
    this.amountCents,
    required this.validFrom,
    this.validUntil,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['category_id'] = Variable<String>(categoryId);
    {
      map['kind'] = Variable<String>($BudgetsTable.$converterkind.toSql(kind));
    }
    if (!nullToAbsent || basisPoints != null) {
      map['basis_points'] = Variable<int>(basisPoints);
    }
    if (!nullToAbsent || amountCents != null) {
      map['amount_cents'] = Variable<int>(amountCents);
    }
    {
      map['valid_from'] = Variable<int>(
        $BudgetsTable.$convertervalidFrom.toSql(validFrom),
      );
    }
    if (!nullToAbsent || validUntil != null) {
      map['valid_until'] = Variable<int>(
        $BudgetsTable.$convertervalidUntiln.toSql(validUntil),
      );
    }
    return map;
  }

  BudgetsCompanion toCompanion(bool nullToAbsent) {
    return BudgetsCompanion(
      id: Value(id),
      categoryId: Value(categoryId),
      kind: Value(kind),
      basisPoints: basisPoints == null && nullToAbsent
          ? const Value.absent()
          : Value(basisPoints),
      amountCents: amountCents == null && nullToAbsent
          ? const Value.absent()
          : Value(amountCents),
      validFrom: Value(validFrom),
      validUntil: validUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(validUntil),
    );
  }

  factory BudgetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetRow(
      id: serializer.fromJson<String>(json['id']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      kind: $BudgetsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      basisPoints: serializer.fromJson<int?>(json['basisPoints']),
      amountCents: serializer.fromJson<int?>(json['amountCents']),
      validFrom: serializer.fromJson<YearMonth>(json['validFrom']),
      validUntil: serializer.fromJson<YearMonth?>(json['validUntil']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'categoryId': serializer.toJson<String>(categoryId),
      'kind': serializer.toJson<String>(
        $BudgetsTable.$converterkind.toJson(kind),
      ),
      'basisPoints': serializer.toJson<int?>(basisPoints),
      'amountCents': serializer.toJson<int?>(amountCents),
      'validFrom': serializer.toJson<YearMonth>(validFrom),
      'validUntil': serializer.toJson<YearMonth?>(validUntil),
    };
  }

  BudgetRow copyWith({
    String? id,
    String? categoryId,
    BudgetKind? kind,
    Value<int?> basisPoints = const Value.absent(),
    Value<int?> amountCents = const Value.absent(),
    YearMonth? validFrom,
    Value<YearMonth?> validUntil = const Value.absent(),
  }) => BudgetRow(
    id: id ?? this.id,
    categoryId: categoryId ?? this.categoryId,
    kind: kind ?? this.kind,
    basisPoints: basisPoints.present ? basisPoints.value : this.basisPoints,
    amountCents: amountCents.present ? amountCents.value : this.amountCents,
    validFrom: validFrom ?? this.validFrom,
    validUntil: validUntil.present ? validUntil.value : this.validUntil,
  );
  BudgetRow copyWithCompanion(BudgetsCompanion data) {
    return BudgetRow(
      id: data.id.present ? data.id.value : this.id,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      kind: data.kind.present ? data.kind.value : this.kind,
      basisPoints: data.basisPoints.present
          ? data.basisPoints.value
          : this.basisPoints,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validUntil: data.validUntil.present
          ? data.validUntil.value
          : this.validUntil,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetRow(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('kind: $kind, ')
          ..write('basisPoints: $basisPoints, ')
          ..write('amountCents: $amountCents, ')
          ..write('validFrom: $validFrom, ')
          ..write('validUntil: $validUntil')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    categoryId,
    kind,
    basisPoints,
    amountCents,
    validFrom,
    validUntil,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetRow &&
          other.id == this.id &&
          other.categoryId == this.categoryId &&
          other.kind == this.kind &&
          other.basisPoints == this.basisPoints &&
          other.amountCents == this.amountCents &&
          other.validFrom == this.validFrom &&
          other.validUntil == this.validUntil);
}

class BudgetsCompanion extends UpdateCompanion<BudgetRow> {
  final Value<String> id;
  final Value<String> categoryId;
  final Value<BudgetKind> kind;
  final Value<int?> basisPoints;
  final Value<int?> amountCents;
  final Value<YearMonth> validFrom;
  final Value<YearMonth?> validUntil;
  final Value<int> rowid;
  const BudgetsCompanion({
    this.id = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.kind = const Value.absent(),
    this.basisPoints = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validUntil = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetsCompanion.insert({
    required String id,
    required String categoryId,
    required BudgetKind kind,
    this.basisPoints = const Value.absent(),
    this.amountCents = const Value.absent(),
    required YearMonth validFrom,
    this.validUntil = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       categoryId = Value(categoryId),
       kind = Value(kind),
       validFrom = Value(validFrom);
  static Insertable<BudgetRow> custom({
    Expression<String>? id,
    Expression<String>? categoryId,
    Expression<String>? kind,
    Expression<int>? basisPoints,
    Expression<int>? amountCents,
    Expression<int>? validFrom,
    Expression<int>? validUntil,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (categoryId != null) 'category_id': categoryId,
      if (kind != null) 'kind': kind,
      if (basisPoints != null) 'basis_points': basisPoints,
      if (amountCents != null) 'amount_cents': amountCents,
      if (validFrom != null) 'valid_from': validFrom,
      if (validUntil != null) 'valid_until': validUntil,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetsCompanion copyWith({
    Value<String>? id,
    Value<String>? categoryId,
    Value<BudgetKind>? kind,
    Value<int?>? basisPoints,
    Value<int?>? amountCents,
    Value<YearMonth>? validFrom,
    Value<YearMonth?>? validUntil,
    Value<int>? rowid,
  }) {
    return BudgetsCompanion(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      kind: kind ?? this.kind,
      basisPoints: basisPoints ?? this.basisPoints,
      amountCents: amountCents ?? this.amountCents,
      validFrom: validFrom ?? this.validFrom,
      validUntil: validUntil ?? this.validUntil,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $BudgetsTable.$converterkind.toSql(kind.value),
      );
    }
    if (basisPoints.present) {
      map['basis_points'] = Variable<int>(basisPoints.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<int>(
        $BudgetsTable.$convertervalidFrom.toSql(validFrom.value),
      );
    }
    if (validUntil.present) {
      map['valid_until'] = Variable<int>(
        $BudgetsTable.$convertervalidUntiln.toSql(validUntil.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetsCompanion(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('kind: $kind, ')
          ..write('basisPoints: $basisPoints, ')
          ..write('amountCents: $amountCents, ')
          ..write('validFrom: $validFrom, ')
          ..write('validUntil: $validUntil, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, SettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => id.equals(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _biometricsEnabledMeta = const VerificationMeta(
    'biometricsEnabled',
  );
  @override
  late final GeneratedColumn<bool> biometricsEnabled = GeneratedColumn<bool>(
    'biometrics_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("biometrics_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lockAfterSecondsMeta = const VerificationMeta(
    'lockAfterSeconds',
  );
  @override
  late final GeneratedColumn<int> lockAfterSeconds = GeneratedColumn<int>(
    'lock_after_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(30),
  );
  static const VerificationMeta _discreetModeMeta = const VerificationMeta(
    'discreetMode',
  );
  @override
  late final GeneratedColumn<bool> discreetMode = GeneratedColumn<bool>(
    'discreet_mode',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("discreet_mode" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _onboardingDoneMeta = const VerificationMeta(
    'onboardingDone',
  );
  @override
  late final GeneratedColumn<bool> onboardingDone = GeneratedColumn<bool>(
    'onboarding_done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("onboarding_done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _referenceIncomeCentsMeta =
      const VerificationMeta('referenceIncomeCents');
  @override
  late final GeneratedColumn<int> referenceIncomeCents = GeneratedColumn<int>(
    'reference_income_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _investmentGoalCentsMeta =
      const VerificationMeta('investmentGoalCents');
  @override
  late final GeneratedColumn<int> investmentGoalCents = GeneratedColumn<int>(
    'investment_goal_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastManualAccountIdMeta =
      const VerificationMeta('lastManualAccountId');
  @override
  late final GeneratedColumn<String> lastManualAccountId =
      GeneratedColumn<String>(
        'last_manual_account_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    biometricsEnabled,
    lockAfterSeconds,
    discreetMode,
    onboardingDone,
    referenceIncomeCents,
    investmentGoalCents,
    lastManualAccountId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('biometrics_enabled')) {
      context.handle(
        _biometricsEnabledMeta,
        biometricsEnabled.isAcceptableOrUnknown(
          data['biometrics_enabled']!,
          _biometricsEnabledMeta,
        ),
      );
    }
    if (data.containsKey('lock_after_seconds')) {
      context.handle(
        _lockAfterSecondsMeta,
        lockAfterSeconds.isAcceptableOrUnknown(
          data['lock_after_seconds']!,
          _lockAfterSecondsMeta,
        ),
      );
    }
    if (data.containsKey('discreet_mode')) {
      context.handle(
        _discreetModeMeta,
        discreetMode.isAcceptableOrUnknown(
          data['discreet_mode']!,
          _discreetModeMeta,
        ),
      );
    }
    if (data.containsKey('onboarding_done')) {
      context.handle(
        _onboardingDoneMeta,
        onboardingDone.isAcceptableOrUnknown(
          data['onboarding_done']!,
          _onboardingDoneMeta,
        ),
      );
    }
    if (data.containsKey('reference_income_cents')) {
      context.handle(
        _referenceIncomeCentsMeta,
        referenceIncomeCents.isAcceptableOrUnknown(
          data['reference_income_cents']!,
          _referenceIncomeCentsMeta,
        ),
      );
    }
    if (data.containsKey('investment_goal_cents')) {
      context.handle(
        _investmentGoalCentsMeta,
        investmentGoalCents.isAcceptableOrUnknown(
          data['investment_goal_cents']!,
          _investmentGoalCentsMeta,
        ),
      );
    }
    if (data.containsKey('last_manual_account_id')) {
      context.handle(
        _lastManualAccountIdMeta,
        lastManualAccountId.isAcceptableOrUnknown(
          data['last_manual_account_id']!,
          _lastManualAccountIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      biometricsEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}biometrics_enabled'],
      )!,
      lockAfterSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lock_after_seconds'],
      )!,
      discreetMode: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}discreet_mode'],
      )!,
      onboardingDone: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}onboarding_done'],
      )!,
      referenceIncomeCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reference_income_cents'],
      ),
      investmentGoalCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}investment_goal_cents'],
      ),
      lastManualAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_manual_account_id'],
      ),
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class SettingsRow extends DataClass implements Insertable<SettingsRow> {
  final int id;
  final bool biometricsEnabled;

  /// R13.2: rebloqueio após 30 s em segundo plano.
  final int lockAfterSeconds;

  /// R13.5.
  final bool discreetMode;
  final bool onboardingDone;

  /// R10.3: base para tetos em %.
  final int? referenceIncomeCents;
  final int? investmentGoalCents;

  /// R9.3: última conta usada no "+ Lançar".
  final String? lastManualAccountId;
  const SettingsRow({
    required this.id,
    required this.biometricsEnabled,
    required this.lockAfterSeconds,
    required this.discreetMode,
    required this.onboardingDone,
    this.referenceIncomeCents,
    this.investmentGoalCents,
    this.lastManualAccountId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['biometrics_enabled'] = Variable<bool>(biometricsEnabled);
    map['lock_after_seconds'] = Variable<int>(lockAfterSeconds);
    map['discreet_mode'] = Variable<bool>(discreetMode);
    map['onboarding_done'] = Variable<bool>(onboardingDone);
    if (!nullToAbsent || referenceIncomeCents != null) {
      map['reference_income_cents'] = Variable<int>(referenceIncomeCents);
    }
    if (!nullToAbsent || investmentGoalCents != null) {
      map['investment_goal_cents'] = Variable<int>(investmentGoalCents);
    }
    if (!nullToAbsent || lastManualAccountId != null) {
      map['last_manual_account_id'] = Variable<String>(lastManualAccountId);
    }
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      id: Value(id),
      biometricsEnabled: Value(biometricsEnabled),
      lockAfterSeconds: Value(lockAfterSeconds),
      discreetMode: Value(discreetMode),
      onboardingDone: Value(onboardingDone),
      referenceIncomeCents: referenceIncomeCents == null && nullToAbsent
          ? const Value.absent()
          : Value(referenceIncomeCents),
      investmentGoalCents: investmentGoalCents == null && nullToAbsent
          ? const Value.absent()
          : Value(investmentGoalCents),
      lastManualAccountId: lastManualAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastManualAccountId),
    );
  }

  factory SettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsRow(
      id: serializer.fromJson<int>(json['id']),
      biometricsEnabled: serializer.fromJson<bool>(json['biometricsEnabled']),
      lockAfterSeconds: serializer.fromJson<int>(json['lockAfterSeconds']),
      discreetMode: serializer.fromJson<bool>(json['discreetMode']),
      onboardingDone: serializer.fromJson<bool>(json['onboardingDone']),
      referenceIncomeCents: serializer.fromJson<int?>(
        json['referenceIncomeCents'],
      ),
      investmentGoalCents: serializer.fromJson<int?>(
        json['investmentGoalCents'],
      ),
      lastManualAccountId: serializer.fromJson<String?>(
        json['lastManualAccountId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'biometricsEnabled': serializer.toJson<bool>(biometricsEnabled),
      'lockAfterSeconds': serializer.toJson<int>(lockAfterSeconds),
      'discreetMode': serializer.toJson<bool>(discreetMode),
      'onboardingDone': serializer.toJson<bool>(onboardingDone),
      'referenceIncomeCents': serializer.toJson<int?>(referenceIncomeCents),
      'investmentGoalCents': serializer.toJson<int?>(investmentGoalCents),
      'lastManualAccountId': serializer.toJson<String?>(lastManualAccountId),
    };
  }

  SettingsRow copyWith({
    int? id,
    bool? biometricsEnabled,
    int? lockAfterSeconds,
    bool? discreetMode,
    bool? onboardingDone,
    Value<int?> referenceIncomeCents = const Value.absent(),
    Value<int?> investmentGoalCents = const Value.absent(),
    Value<String?> lastManualAccountId = const Value.absent(),
  }) => SettingsRow(
    id: id ?? this.id,
    biometricsEnabled: biometricsEnabled ?? this.biometricsEnabled,
    lockAfterSeconds: lockAfterSeconds ?? this.lockAfterSeconds,
    discreetMode: discreetMode ?? this.discreetMode,
    onboardingDone: onboardingDone ?? this.onboardingDone,
    referenceIncomeCents: referenceIncomeCents.present
        ? referenceIncomeCents.value
        : this.referenceIncomeCents,
    investmentGoalCents: investmentGoalCents.present
        ? investmentGoalCents.value
        : this.investmentGoalCents,
    lastManualAccountId: lastManualAccountId.present
        ? lastManualAccountId.value
        : this.lastManualAccountId,
  );
  SettingsRow copyWithCompanion(AppSettingsCompanion data) {
    return SettingsRow(
      id: data.id.present ? data.id.value : this.id,
      biometricsEnabled: data.biometricsEnabled.present
          ? data.biometricsEnabled.value
          : this.biometricsEnabled,
      lockAfterSeconds: data.lockAfterSeconds.present
          ? data.lockAfterSeconds.value
          : this.lockAfterSeconds,
      discreetMode: data.discreetMode.present
          ? data.discreetMode.value
          : this.discreetMode,
      onboardingDone: data.onboardingDone.present
          ? data.onboardingDone.value
          : this.onboardingDone,
      referenceIncomeCents: data.referenceIncomeCents.present
          ? data.referenceIncomeCents.value
          : this.referenceIncomeCents,
      investmentGoalCents: data.investmentGoalCents.present
          ? data.investmentGoalCents.value
          : this.investmentGoalCents,
      lastManualAccountId: data.lastManualAccountId.present
          ? data.lastManualAccountId.value
          : this.lastManualAccountId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsRow(')
          ..write('id: $id, ')
          ..write('biometricsEnabled: $biometricsEnabled, ')
          ..write('lockAfterSeconds: $lockAfterSeconds, ')
          ..write('discreetMode: $discreetMode, ')
          ..write('onboardingDone: $onboardingDone, ')
          ..write('referenceIncomeCents: $referenceIncomeCents, ')
          ..write('investmentGoalCents: $investmentGoalCents, ')
          ..write('lastManualAccountId: $lastManualAccountId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    biometricsEnabled,
    lockAfterSeconds,
    discreetMode,
    onboardingDone,
    referenceIncomeCents,
    investmentGoalCents,
    lastManualAccountId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsRow &&
          other.id == this.id &&
          other.biometricsEnabled == this.biometricsEnabled &&
          other.lockAfterSeconds == this.lockAfterSeconds &&
          other.discreetMode == this.discreetMode &&
          other.onboardingDone == this.onboardingDone &&
          other.referenceIncomeCents == this.referenceIncomeCents &&
          other.investmentGoalCents == this.investmentGoalCents &&
          other.lastManualAccountId == this.lastManualAccountId);
}

class AppSettingsCompanion extends UpdateCompanion<SettingsRow> {
  final Value<int> id;
  final Value<bool> biometricsEnabled;
  final Value<int> lockAfterSeconds;
  final Value<bool> discreetMode;
  final Value<bool> onboardingDone;
  final Value<int?> referenceIncomeCents;
  final Value<int?> investmentGoalCents;
  final Value<String?> lastManualAccountId;
  const AppSettingsCompanion({
    this.id = const Value.absent(),
    this.biometricsEnabled = const Value.absent(),
    this.lockAfterSeconds = const Value.absent(),
    this.discreetMode = const Value.absent(),
    this.onboardingDone = const Value.absent(),
    this.referenceIncomeCents = const Value.absent(),
    this.investmentGoalCents = const Value.absent(),
    this.lastManualAccountId = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    this.id = const Value.absent(),
    this.biometricsEnabled = const Value.absent(),
    this.lockAfterSeconds = const Value.absent(),
    this.discreetMode = const Value.absent(),
    this.onboardingDone = const Value.absent(),
    this.referenceIncomeCents = const Value.absent(),
    this.investmentGoalCents = const Value.absent(),
    this.lastManualAccountId = const Value.absent(),
  });
  static Insertable<SettingsRow> custom({
    Expression<int>? id,
    Expression<bool>? biometricsEnabled,
    Expression<int>? lockAfterSeconds,
    Expression<bool>? discreetMode,
    Expression<bool>? onboardingDone,
    Expression<int>? referenceIncomeCents,
    Expression<int>? investmentGoalCents,
    Expression<String>? lastManualAccountId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (biometricsEnabled != null) 'biometrics_enabled': biometricsEnabled,
      if (lockAfterSeconds != null) 'lock_after_seconds': lockAfterSeconds,
      if (discreetMode != null) 'discreet_mode': discreetMode,
      if (onboardingDone != null) 'onboarding_done': onboardingDone,
      if (referenceIncomeCents != null)
        'reference_income_cents': referenceIncomeCents,
      if (investmentGoalCents != null)
        'investment_goal_cents': investmentGoalCents,
      if (lastManualAccountId != null)
        'last_manual_account_id': lastManualAccountId,
    });
  }

  AppSettingsCompanion copyWith({
    Value<int>? id,
    Value<bool>? biometricsEnabled,
    Value<int>? lockAfterSeconds,
    Value<bool>? discreetMode,
    Value<bool>? onboardingDone,
    Value<int?>? referenceIncomeCents,
    Value<int?>? investmentGoalCents,
    Value<String?>? lastManualAccountId,
  }) {
    return AppSettingsCompanion(
      id: id ?? this.id,
      biometricsEnabled: biometricsEnabled ?? this.biometricsEnabled,
      lockAfterSeconds: lockAfterSeconds ?? this.lockAfterSeconds,
      discreetMode: discreetMode ?? this.discreetMode,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      referenceIncomeCents: referenceIncomeCents ?? this.referenceIncomeCents,
      investmentGoalCents: investmentGoalCents ?? this.investmentGoalCents,
      lastManualAccountId: lastManualAccountId ?? this.lastManualAccountId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (biometricsEnabled.present) {
      map['biometrics_enabled'] = Variable<bool>(biometricsEnabled.value);
    }
    if (lockAfterSeconds.present) {
      map['lock_after_seconds'] = Variable<int>(lockAfterSeconds.value);
    }
    if (discreetMode.present) {
      map['discreet_mode'] = Variable<bool>(discreetMode.value);
    }
    if (onboardingDone.present) {
      map['onboarding_done'] = Variable<bool>(onboardingDone.value);
    }
    if (referenceIncomeCents.present) {
      map['reference_income_cents'] = Variable<int>(referenceIncomeCents.value);
    }
    if (investmentGoalCents.present) {
      map['investment_goal_cents'] = Variable<int>(investmentGoalCents.value);
    }
    if (lastManualAccountId.present) {
      map['last_manual_account_id'] = Variable<String>(
        lastManualAccountId.value,
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('id: $id, ')
          ..write('biometricsEnabled: $biometricsEnabled, ')
          ..write('lockAfterSeconds: $lockAfterSeconds, ')
          ..write('discreetMode: $discreetMode, ')
          ..write('onboardingDone: $onboardingDone, ')
          ..write('referenceIncomeCents: $referenceIncomeCents, ')
          ..write('investmentGoalCents: $investmentGoalCents, ')
          ..write('lastManualAccountId: $lastManualAccountId')
          ..write(')'))
        .toString();
  }
}

class $NotificationSuggestionsTable extends NotificationSuggestions
    with TableInfo<$NotificationSuggestionsTable, SuggestionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationSuggestionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noticeKeyMeta = const VerificationMeta(
    'noticeKey',
  );
  @override
  late final GeneratedColumn<String> noticeKey = GeneratedColumn<String>(
    'notice_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _packageMeta = const VerificationMeta(
    'package',
  );
  @override
  late final GeneratedColumn<String> package = GeneratedColumn<String>(
    'package',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fingerprintMeta = const VerificationMeta(
    'fingerprint',
  );
  @override
  late final GeneratedColumn<String> fingerprint = GeneratedColumn<String>(
    'fingerprint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _postedAtMeta = const VerificationMeta(
    'postedAt',
  );
  @override
  late final GeneratedColumn<DateTime> postedAt = GeneratedColumn<DateTime>(
    'posted_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SuggestionStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SuggestionStatus>(
        $NotificationSuggestionsTable.$converterstatus,
      );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _merchantMeta = const VerificationMeta(
    'merchant',
  );
  @override
  late final GeneratedColumn<String> merchant = GeneratedColumn<String>(
    'merchant',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BankNoticeKind?, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<BankNoticeKind?>(
        $NotificationSuggestionsTable.$converterkindn,
      );
  static const VerificationMeta _installmentsMeta = const VerificationMeta(
    'installments',
  );
  @override
  late final GeneratedColumn<int> installments = GeneratedColumn<int>(
    'installments',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _chosenAccountIdMeta = const VerificationMeta(
    'chosenAccountId',
  );
  @override
  late final GeneratedColumn<String> chosenAccountId = GeneratedColumn<String>(
    'chosen_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _chosenCategoryIdMeta = const VerificationMeta(
    'chosenCategoryId',
  );
  @override
  late final GeneratedColumn<String> chosenCategoryId = GeneratedColumn<String>(
    'chosen_category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _rawTextMeta = const VerificationMeta(
    'rawText',
  );
  @override
  late final GeneratedColumn<String> rawText = GeneratedColumn<String>(
    'raw_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    noticeKey,
    package,
    fingerprint,
    postedAt,
    status,
    amountCents,
    merchant,
    kind,
    installments,
    chosenAccountId,
    chosenCategoryId,
    rawText,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notification_suggestions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SuggestionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('notice_key')) {
      context.handle(
        _noticeKeyMeta,
        noticeKey.isAcceptableOrUnknown(data['notice_key']!, _noticeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_noticeKeyMeta);
    }
    if (data.containsKey('package')) {
      context.handle(
        _packageMeta,
        package.isAcceptableOrUnknown(data['package']!, _packageMeta),
      );
    } else if (isInserting) {
      context.missing(_packageMeta);
    }
    if (data.containsKey('fingerprint')) {
      context.handle(
        _fingerprintMeta,
        fingerprint.isAcceptableOrUnknown(
          data['fingerprint']!,
          _fingerprintMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fingerprintMeta);
    }
    if (data.containsKey('posted_at')) {
      context.handle(
        _postedAtMeta,
        postedAt.isAcceptableOrUnknown(data['posted_at']!, _postedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_postedAtMeta);
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    }
    if (data.containsKey('merchant')) {
      context.handle(
        _merchantMeta,
        merchant.isAcceptableOrUnknown(data['merchant']!, _merchantMeta),
      );
    }
    if (data.containsKey('installments')) {
      context.handle(
        _installmentsMeta,
        installments.isAcceptableOrUnknown(
          data['installments']!,
          _installmentsMeta,
        ),
      );
    }
    if (data.containsKey('chosen_account_id')) {
      context.handle(
        _chosenAccountIdMeta,
        chosenAccountId.isAcceptableOrUnknown(
          data['chosen_account_id']!,
          _chosenAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('chosen_category_id')) {
      context.handle(
        _chosenCategoryIdMeta,
        chosenCategoryId.isAcceptableOrUnknown(
          data['chosen_category_id']!,
          _chosenCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('raw_text')) {
      context.handle(
        _rawTextMeta,
        rawText.isAcceptableOrUnknown(data['raw_text']!, _rawTextMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SuggestionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SuggestionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      noticeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notice_key'],
      )!,
      package: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package'],
      )!,
      fingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint'],
      )!,
      postedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}posted_at'],
      )!,
      status: $NotificationSuggestionsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      ),
      merchant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant'],
      ),
      kind: $NotificationSuggestionsTable.$converterkindn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        ),
      ),
      installments: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installments'],
      )!,
      chosenAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chosen_account_id'],
      ),
      chosenCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chosen_category_id'],
      ),
      rawText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_text'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $NotificationSuggestionsTable createAlias(String alias) {
    return $NotificationSuggestionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SuggestionStatus, String, String> $converterstatus =
      const EnumNameConverter<SuggestionStatus>(SuggestionStatus.values);
  static JsonTypeConverter2<BankNoticeKind, String, String> $converterkind =
      const EnumNameConverter<BankNoticeKind>(BankNoticeKind.values);
  static JsonTypeConverter2<BankNoticeKind?, String?, String?> $converterkindn =
      JsonTypeConverter2.asNullable($converterkind);
}

class SuggestionRow extends DataClass implements Insertable<SuggestionRow> {
  final String id;
  final String noticeKey;
  final String package;
  final String fingerprint;
  final DateTime postedAt;
  final SuggestionStatus status;
  final int? amountCents;
  final String? merchant;
  final BankNoticeKind? kind;
  final int installments;
  final String? chosenAccountId;
  final String? chosenCategoryId;
  final String? rawText;
  final DateTime createdAt;
  const SuggestionRow({
    required this.id,
    required this.noticeKey,
    required this.package,
    required this.fingerprint,
    required this.postedAt,
    required this.status,
    this.amountCents,
    this.merchant,
    this.kind,
    required this.installments,
    this.chosenAccountId,
    this.chosenCategoryId,
    this.rawText,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['notice_key'] = Variable<String>(noticeKey);
    map['package'] = Variable<String>(package);
    map['fingerprint'] = Variable<String>(fingerprint);
    map['posted_at'] = Variable<DateTime>(postedAt);
    {
      map['status'] = Variable<String>(
        $NotificationSuggestionsTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || amountCents != null) {
      map['amount_cents'] = Variable<int>(amountCents);
    }
    if (!nullToAbsent || merchant != null) {
      map['merchant'] = Variable<String>(merchant);
    }
    if (!nullToAbsent || kind != null) {
      map['kind'] = Variable<String>(
        $NotificationSuggestionsTable.$converterkindn.toSql(kind),
      );
    }
    map['installments'] = Variable<int>(installments);
    if (!nullToAbsent || chosenAccountId != null) {
      map['chosen_account_id'] = Variable<String>(chosenAccountId);
    }
    if (!nullToAbsent || chosenCategoryId != null) {
      map['chosen_category_id'] = Variable<String>(chosenCategoryId);
    }
    if (!nullToAbsent || rawText != null) {
      map['raw_text'] = Variable<String>(rawText);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  NotificationSuggestionsCompanion toCompanion(bool nullToAbsent) {
    return NotificationSuggestionsCompanion(
      id: Value(id),
      noticeKey: Value(noticeKey),
      package: Value(package),
      fingerprint: Value(fingerprint),
      postedAt: Value(postedAt),
      status: Value(status),
      amountCents: amountCents == null && nullToAbsent
          ? const Value.absent()
          : Value(amountCents),
      merchant: merchant == null && nullToAbsent
          ? const Value.absent()
          : Value(merchant),
      kind: kind == null && nullToAbsent ? const Value.absent() : Value(kind),
      installments: Value(installments),
      chosenAccountId: chosenAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(chosenAccountId),
      chosenCategoryId: chosenCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(chosenCategoryId),
      rawText: rawText == null && nullToAbsent
          ? const Value.absent()
          : Value(rawText),
      createdAt: Value(createdAt),
    );
  }

  factory SuggestionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SuggestionRow(
      id: serializer.fromJson<String>(json['id']),
      noticeKey: serializer.fromJson<String>(json['noticeKey']),
      package: serializer.fromJson<String>(json['package']),
      fingerprint: serializer.fromJson<String>(json['fingerprint']),
      postedAt: serializer.fromJson<DateTime>(json['postedAt']),
      status: $NotificationSuggestionsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      amountCents: serializer.fromJson<int?>(json['amountCents']),
      merchant: serializer.fromJson<String?>(json['merchant']),
      kind: $NotificationSuggestionsTable.$converterkindn.fromJson(
        serializer.fromJson<String?>(json['kind']),
      ),
      installments: serializer.fromJson<int>(json['installments']),
      chosenAccountId: serializer.fromJson<String?>(json['chosenAccountId']),
      chosenCategoryId: serializer.fromJson<String?>(json['chosenCategoryId']),
      rawText: serializer.fromJson<String?>(json['rawText']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'noticeKey': serializer.toJson<String>(noticeKey),
      'package': serializer.toJson<String>(package),
      'fingerprint': serializer.toJson<String>(fingerprint),
      'postedAt': serializer.toJson<DateTime>(postedAt),
      'status': serializer.toJson<String>(
        $NotificationSuggestionsTable.$converterstatus.toJson(status),
      ),
      'amountCents': serializer.toJson<int?>(amountCents),
      'merchant': serializer.toJson<String?>(merchant),
      'kind': serializer.toJson<String?>(
        $NotificationSuggestionsTable.$converterkindn.toJson(kind),
      ),
      'installments': serializer.toJson<int>(installments),
      'chosenAccountId': serializer.toJson<String?>(chosenAccountId),
      'chosenCategoryId': serializer.toJson<String?>(chosenCategoryId),
      'rawText': serializer.toJson<String?>(rawText),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SuggestionRow copyWith({
    String? id,
    String? noticeKey,
    String? package,
    String? fingerprint,
    DateTime? postedAt,
    SuggestionStatus? status,
    Value<int?> amountCents = const Value.absent(),
    Value<String?> merchant = const Value.absent(),
    Value<BankNoticeKind?> kind = const Value.absent(),
    int? installments,
    Value<String?> chosenAccountId = const Value.absent(),
    Value<String?> chosenCategoryId = const Value.absent(),
    Value<String?> rawText = const Value.absent(),
    DateTime? createdAt,
  }) => SuggestionRow(
    id: id ?? this.id,
    noticeKey: noticeKey ?? this.noticeKey,
    package: package ?? this.package,
    fingerprint: fingerprint ?? this.fingerprint,
    postedAt: postedAt ?? this.postedAt,
    status: status ?? this.status,
    amountCents: amountCents.present ? amountCents.value : this.amountCents,
    merchant: merchant.present ? merchant.value : this.merchant,
    kind: kind.present ? kind.value : this.kind,
    installments: installments ?? this.installments,
    chosenAccountId: chosenAccountId.present
        ? chosenAccountId.value
        : this.chosenAccountId,
    chosenCategoryId: chosenCategoryId.present
        ? chosenCategoryId.value
        : this.chosenCategoryId,
    rawText: rawText.present ? rawText.value : this.rawText,
    createdAt: createdAt ?? this.createdAt,
  );
  SuggestionRow copyWithCompanion(NotificationSuggestionsCompanion data) {
    return SuggestionRow(
      id: data.id.present ? data.id.value : this.id,
      noticeKey: data.noticeKey.present ? data.noticeKey.value : this.noticeKey,
      package: data.package.present ? data.package.value : this.package,
      fingerprint: data.fingerprint.present
          ? data.fingerprint.value
          : this.fingerprint,
      postedAt: data.postedAt.present ? data.postedAt.value : this.postedAt,
      status: data.status.present ? data.status.value : this.status,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      merchant: data.merchant.present ? data.merchant.value : this.merchant,
      kind: data.kind.present ? data.kind.value : this.kind,
      installments: data.installments.present
          ? data.installments.value
          : this.installments,
      chosenAccountId: data.chosenAccountId.present
          ? data.chosenAccountId.value
          : this.chosenAccountId,
      chosenCategoryId: data.chosenCategoryId.present
          ? data.chosenCategoryId.value
          : this.chosenCategoryId,
      rawText: data.rawText.present ? data.rawText.value : this.rawText,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SuggestionRow(')
          ..write('id: $id, ')
          ..write('noticeKey: $noticeKey, ')
          ..write('package: $package, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('postedAt: $postedAt, ')
          ..write('status: $status, ')
          ..write('amountCents: $amountCents, ')
          ..write('merchant: $merchant, ')
          ..write('kind: $kind, ')
          ..write('installments: $installments, ')
          ..write('chosenAccountId: $chosenAccountId, ')
          ..write('chosenCategoryId: $chosenCategoryId, ')
          ..write('rawText: $rawText, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    noticeKey,
    package,
    fingerprint,
    postedAt,
    status,
    amountCents,
    merchant,
    kind,
    installments,
    chosenAccountId,
    chosenCategoryId,
    rawText,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SuggestionRow &&
          other.id == this.id &&
          other.noticeKey == this.noticeKey &&
          other.package == this.package &&
          other.fingerprint == this.fingerprint &&
          other.postedAt == this.postedAt &&
          other.status == this.status &&
          other.amountCents == this.amountCents &&
          other.merchant == this.merchant &&
          other.kind == this.kind &&
          other.installments == this.installments &&
          other.chosenAccountId == this.chosenAccountId &&
          other.chosenCategoryId == this.chosenCategoryId &&
          other.rawText == this.rawText &&
          other.createdAt == this.createdAt);
}

class NotificationSuggestionsCompanion extends UpdateCompanion<SuggestionRow> {
  final Value<String> id;
  final Value<String> noticeKey;
  final Value<String> package;
  final Value<String> fingerprint;
  final Value<DateTime> postedAt;
  final Value<SuggestionStatus> status;
  final Value<int?> amountCents;
  final Value<String?> merchant;
  final Value<BankNoticeKind?> kind;
  final Value<int> installments;
  final Value<String?> chosenAccountId;
  final Value<String?> chosenCategoryId;
  final Value<String?> rawText;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const NotificationSuggestionsCompanion({
    this.id = const Value.absent(),
    this.noticeKey = const Value.absent(),
    this.package = const Value.absent(),
    this.fingerprint = const Value.absent(),
    this.postedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.merchant = const Value.absent(),
    this.kind = const Value.absent(),
    this.installments = const Value.absent(),
    this.chosenAccountId = const Value.absent(),
    this.chosenCategoryId = const Value.absent(),
    this.rawText = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotificationSuggestionsCompanion.insert({
    required String id,
    required String noticeKey,
    required String package,
    required String fingerprint,
    required DateTime postedAt,
    required SuggestionStatus status,
    this.amountCents = const Value.absent(),
    this.merchant = const Value.absent(),
    this.kind = const Value.absent(),
    this.installments = const Value.absent(),
    this.chosenAccountId = const Value.absent(),
    this.chosenCategoryId = const Value.absent(),
    this.rawText = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       noticeKey = Value(noticeKey),
       package = Value(package),
       fingerprint = Value(fingerprint),
       postedAt = Value(postedAt),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<SuggestionRow> custom({
    Expression<String>? id,
    Expression<String>? noticeKey,
    Expression<String>? package,
    Expression<String>? fingerprint,
    Expression<DateTime>? postedAt,
    Expression<String>? status,
    Expression<int>? amountCents,
    Expression<String>? merchant,
    Expression<String>? kind,
    Expression<int>? installments,
    Expression<String>? chosenAccountId,
    Expression<String>? chosenCategoryId,
    Expression<String>? rawText,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (noticeKey != null) 'notice_key': noticeKey,
      if (package != null) 'package': package,
      if (fingerprint != null) 'fingerprint': fingerprint,
      if (postedAt != null) 'posted_at': postedAt,
      if (status != null) 'status': status,
      if (amountCents != null) 'amount_cents': amountCents,
      if (merchant != null) 'merchant': merchant,
      if (kind != null) 'kind': kind,
      if (installments != null) 'installments': installments,
      if (chosenAccountId != null) 'chosen_account_id': chosenAccountId,
      if (chosenCategoryId != null) 'chosen_category_id': chosenCategoryId,
      if (rawText != null) 'raw_text': rawText,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotificationSuggestionsCompanion copyWith({
    Value<String>? id,
    Value<String>? noticeKey,
    Value<String>? package,
    Value<String>? fingerprint,
    Value<DateTime>? postedAt,
    Value<SuggestionStatus>? status,
    Value<int?>? amountCents,
    Value<String?>? merchant,
    Value<BankNoticeKind?>? kind,
    Value<int>? installments,
    Value<String?>? chosenAccountId,
    Value<String?>? chosenCategoryId,
    Value<String?>? rawText,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return NotificationSuggestionsCompanion(
      id: id ?? this.id,
      noticeKey: noticeKey ?? this.noticeKey,
      package: package ?? this.package,
      fingerprint: fingerprint ?? this.fingerprint,
      postedAt: postedAt ?? this.postedAt,
      status: status ?? this.status,
      amountCents: amountCents ?? this.amountCents,
      merchant: merchant ?? this.merchant,
      kind: kind ?? this.kind,
      installments: installments ?? this.installments,
      chosenAccountId: chosenAccountId ?? this.chosenAccountId,
      chosenCategoryId: chosenCategoryId ?? this.chosenCategoryId,
      rawText: rawText ?? this.rawText,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (noticeKey.present) {
      map['notice_key'] = Variable<String>(noticeKey.value);
    }
    if (package.present) {
      map['package'] = Variable<String>(package.value);
    }
    if (fingerprint.present) {
      map['fingerprint'] = Variable<String>(fingerprint.value);
    }
    if (postedAt.present) {
      map['posted_at'] = Variable<DateTime>(postedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $NotificationSuggestionsTable.$converterstatus.toSql(status.value),
      );
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (merchant.present) {
      map['merchant'] = Variable<String>(merchant.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $NotificationSuggestionsTable.$converterkindn.toSql(kind.value),
      );
    }
    if (installments.present) {
      map['installments'] = Variable<int>(installments.value);
    }
    if (chosenAccountId.present) {
      map['chosen_account_id'] = Variable<String>(chosenAccountId.value);
    }
    if (chosenCategoryId.present) {
      map['chosen_category_id'] = Variable<String>(chosenCategoryId.value);
    }
    if (rawText.present) {
      map['raw_text'] = Variable<String>(rawText.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationSuggestionsCompanion(')
          ..write('id: $id, ')
          ..write('noticeKey: $noticeKey, ')
          ..write('package: $package, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('postedAt: $postedAt, ')
          ..write('status: $status, ')
          ..write('amountCents: $amountCents, ')
          ..write('merchant: $merchant, ')
          ..write('kind: $kind, ')
          ..write('installments: $installments, ')
          ..write('chosenAccountId: $chosenAccountId, ')
          ..write('chosenCategoryId: $chosenCategoryId, ')
          ..write('rawText: $rawText, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $StatementsTable statements = $StatementsTable(this);
  late final $ImportBatchesTable importBatches = $ImportBatchesTable(this);
  late final $InstallmentGroupsTable installmentGroups =
      $InstallmentGroupsTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $PeopleTable people = $PeopleTable(this);
  late final $TransactionSharesTable transactionShares =
      $TransactionSharesTable(this);
  late final $MerchantRulesTable merchantRules = $MerchantRulesTable(this);
  late final $BudgetsTable budgets = $BudgetsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $NotificationSuggestionsTable notificationSuggestions =
      $NotificationSuggestionsTable(this);
  late final Index txAccountDate = Index(
    'tx_account_date',
    'CREATE INDEX tx_account_date ON transactions (account_id, purchase_date)',
  );
  late final Index txCompetence = Index(
    'tx_competence',
    'CREATE INDEX tx_competence ON transactions (competence)',
  );
  late final Index txReconciliation = Index(
    'tx_reconciliation',
    'CREATE INDEX tx_reconciliation ON transactions (reconciliation_status)',
  );
  late final Index txBatch = Index(
    'tx_batch',
    'CREATE INDEX tx_batch ON transactions (batch_id)',
  );
  late final Index sharePerson = Index(
    'share_person',
    'CREATE INDEX share_person ON transaction_shares (person_id)',
  );
  late final Index suggestionFingerprint = Index(
    'suggestion_fingerprint',
    'CREATE INDEX suggestion_fingerprint ON notification_suggestions (fingerprint)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    accounts,
    categories,
    statements,
    importBatches,
    installmentGroups,
    transactions,
    people,
    transactionShares,
    merchantRules,
    budgets,
    appSettings,
    notificationSuggestions,
    txAccountDate,
    txCompetence,
    txReconciliation,
    txBatch,
    sharePerson,
    suggestionFingerprint,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'transactions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('transaction_shares', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$AccountsTableCreateCompanionBuilder =
    AccountsCompanion Function({
      required String id,
      required String name,
      required Institution institution,
      required AccountKind kind,
      Value<int?> closingDay,
      Value<int?> dueDay,
      Value<String?> fileAccountId,
      Value<bool> isSystem,
      Value<bool> archived,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$AccountsTableUpdateCompanionBuilder =
    AccountsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<Institution> institution,
      Value<AccountKind> kind,
      Value<int?> closingDay,
      Value<int?> dueDay,
      Value<String?> fileAccountId,
      Value<bool> isSystem,
      Value<bool> archived,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$AccountsTableReferences
    extends BaseReferences<_$AppDatabase, $AccountsTable, AccountRow> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$StatementsTable, List<StatementRow>>
  _statementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.statements,
    aliasName: 'accounts__id__statements__account_id',
  );

  $$StatementsTableProcessedTableManager get statementsRefs {
    final manager = $$StatementsTableTableManager(
      $_db,
      $_db.statements,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_statementsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ImportBatchesTable, List<ImportBatchRow>>
  _importBatchesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.importBatches,
    aliasName: 'accounts__id__import_batches__account_id',
  );

  $$ImportBatchesTableProcessedTableManager get importBatchesRefs {
    final manager = $$ImportBatchesTableTableManager(
      $_db,
      $_db.importBatches,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_importBatchesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$InstallmentGroupsTable, List<InstallmentGroupRow>>
  _installmentGroupsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.installmentGroups,
        aliasName: 'accounts__id__installment_groups__account_id',
      );

  $$InstallmentGroupsTableProcessedTableManager get installmentGroupsRefs {
    final manager = $$InstallmentGroupsTableTableManager(
      $_db,
      $_db.installmentGroups,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _installmentGroupsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<TransactionRow>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'accounts__id__transactions__account_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$NotificationSuggestionsTable, List<SuggestionRow>>
  _notificationSuggestionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.notificationSuggestions,
        aliasName: 'accounts__id__notification_suggestions__chosen_account_id',
      );

  $$NotificationSuggestionsTableProcessedTableManager
  get notificationSuggestionsRefs {
    final manager =
        $$NotificationSuggestionsTableTableManager(
          $_db,
          $_db.notificationSuggestions,
        ).filter(
          (f) => f.chosenAccountId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _notificationSuggestionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Institution, Institution, String>
  get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<AccountKind, AccountKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get closingDay => $composableBuilder(
    column: $table.closingDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileAccountId => $composableBuilder(
    column: $table.fileAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSystem => $composableBuilder(
    column: $table.isSystem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> statementsRefs(
    Expression<bool> Function($$StatementsTableFilterComposer f) f,
  ) {
    final $$StatementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.statements,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatementsTableFilterComposer(
            $db: $db,
            $table: $db.statements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> importBatchesRefs(
    Expression<bool> Function($$ImportBatchesTableFilterComposer f) f,
  ) {
    final $$ImportBatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.importBatches,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportBatchesTableFilterComposer(
            $db: $db,
            $table: $db.importBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> installmentGroupsRefs(
    Expression<bool> Function($$InstallmentGroupsTableFilterComposer f) f,
  ) {
    final $$InstallmentGroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.installmentGroups,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentGroupsTableFilterComposer(
            $db: $db,
            $table: $db.installmentGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> notificationSuggestionsRefs(
    Expression<bool> Function($$NotificationSuggestionsTableFilterComposer f) f,
  ) {
    final $$NotificationSuggestionsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.notificationSuggestions,
          getReferencedColumn: (t) => t.chosenAccountId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$NotificationSuggestionsTableFilterComposer(
                $db: $db,
                $table: $db.notificationSuggestions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get closingDay => $composableBuilder(
    column: $table.closingDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileAccountId => $composableBuilder(
    column: $table.fileAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSystem => $composableBuilder(
    column: $table.isSystem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Institution, String> get institution =>
      $composableBuilder(
        column: $table.institution,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<AccountKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get closingDay => $composableBuilder(
    column: $table.closingDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dueDay =>
      $composableBuilder(column: $table.dueDay, builder: (column) => column);

  GeneratedColumn<String> get fileAccountId => $composableBuilder(
    column: $table.fileAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSystem =>
      $composableBuilder(column: $table.isSystem, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> statementsRefs<T extends Object>(
    Expression<T> Function($$StatementsTableAnnotationComposer a) f,
  ) {
    final $$StatementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.statements,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatementsTableAnnotationComposer(
            $db: $db,
            $table: $db.statements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> importBatchesRefs<T extends Object>(
    Expression<T> Function($$ImportBatchesTableAnnotationComposer a) f,
  ) {
    final $$ImportBatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.importBatches,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportBatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.importBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> installmentGroupsRefs<T extends Object>(
    Expression<T> Function($$InstallmentGroupsTableAnnotationComposer a) f,
  ) {
    final $$InstallmentGroupsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.installmentGroups,
          getReferencedColumn: (t) => t.accountId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InstallmentGroupsTableAnnotationComposer(
                $db: $db,
                $table: $db.installmentGroups,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> notificationSuggestionsRefs<T extends Object>(
    Expression<T> Function($$NotificationSuggestionsTableAnnotationComposer a)
    f,
  ) {
    final $$NotificationSuggestionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.notificationSuggestions,
          getReferencedColumn: (t) => t.chosenAccountId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$NotificationSuggestionsTableAnnotationComposer(
                $db: $db,
                $table: $db.notificationSuggestions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          AccountRow,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (AccountRow, $$AccountsTableReferences),
          AccountRow,
          PrefetchHooks Function({
            bool statementsRefs,
            bool importBatchesRefs,
            bool installmentGroupsRefs,
            bool transactionsRefs,
            bool notificationSuggestionsRefs,
          })
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<Institution> institution = const Value.absent(),
                Value<AccountKind> kind = const Value.absent(),
                Value<int?> closingDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<String?> fileAccountId = const Value.absent(),
                Value<bool> isSystem = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                name: name,
                institution: institution,
                kind: kind,
                closingDay: closingDay,
                dueDay: dueDay,
                fileAccountId: fileAccountId,
                isSystem: isSystem,
                archived: archived,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required Institution institution,
                required AccountKind kind,
                Value<int?> closingDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<String?> fileAccountId = const Value.absent(),
                Value<bool> isSystem = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                name: name,
                institution: institution,
                kind: kind,
                closingDay: closingDay,
                dueDay: dueDay,
                fileAccountId: fileAccountId,
                isSystem: isSystem,
                archived: archived,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, AccountRow>(table),
                  $$AccountsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                statementsRefs = false,
                importBatchesRefs = false,
                installmentGroupsRefs = false,
                transactionsRefs = false,
                notificationSuggestionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (statementsRefs) db.statements,
                    if (importBatchesRefs) db.importBatches,
                    if (installmentGroupsRefs) db.installmentGroups,
                    if (transactionsRefs) db.transactions,
                    if (notificationSuggestionsRefs) db.notificationSuggestions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (statementsRefs)
                        await $_getPrefetchedDataByColumns<
                          AccountRow,
                          $AccountsTable,
                          StatementRow,
                          $StatementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._statementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).statementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (importBatchesRefs)
                        await $_getPrefetchedDataByColumns<
                          AccountRow,
                          $AccountsTable,
                          ImportBatchRow,
                          $ImportBatchesTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._importBatchesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).importBatchesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (installmentGroupsRefs)
                        await $_getPrefetchedDataByColumns<
                          AccountRow,
                          $AccountsTable,
                          InstallmentGroupRow,
                          $InstallmentGroupsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._installmentGroupsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).installmentGroupsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          AccountRow,
                          $AccountsTable,
                          TransactionRow,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (notificationSuggestionsRefs)
                        await $_getPrefetchedDataByColumns<
                          AccountRow,
                          $AccountsTable,
                          SuggestionRow,
                          $NotificationSuggestionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._notificationSuggestionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).notificationSuggestionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'chosen_account_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      AccountRow,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (AccountRow, $$AccountsTableReferences),
      AccountRow,
      PrefetchHooks Function({
        bool statementsRefs,
        bool importBatchesRefs,
        bool installmentGroupsRefs,
        bool transactionsRefs,
        bool notificationSuggestionsRefs,
      })
    >;
typedef $$CategoriesTableCreateCompanionBuilder =
    CategoriesCompanion Function({
      required String id,
      required String name,
      required String icon,
      Value<int?> colorHue,
      required CategoryNature nature,
      Value<bool> tracked,
      Value<SystemCategory?> systemKey,
      Value<bool> archived,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$CategoriesTableUpdateCompanionBuilder =
    CategoriesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> icon,
      Value<int?> colorHue,
      Value<CategoryNature> nature,
      Value<bool> tracked,
      Value<SystemCategory?> systemKey,
      Value<bool> archived,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$CategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionsTable, List<TransactionRow>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'categories__id__transactions__category_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MerchantRulesTable, List<MerchantRuleRow>>
  _merchantRulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.merchantRules,
    aliasName: 'categories__id__merchant_rules__category_id',
  );

  $$MerchantRulesTableProcessedTableManager get merchantRulesRefs {
    final manager = $$MerchantRulesTableTableManager(
      $_db,
      $_db.merchantRules,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_merchantRulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$BudgetsTable, List<BudgetRow>> _budgetsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.budgets,
    aliasName: 'categories__id__budgets__category_id',
  );

  $$BudgetsTableProcessedTableManager get budgetsRefs {
    final manager = $$BudgetsTableTableManager(
      $_db,
      $_db.budgets,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_budgetsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$NotificationSuggestionsTable, List<SuggestionRow>>
  _notificationSuggestionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.notificationSuggestions,
        aliasName:
            'categories__id__notification_suggestions__chosen_category_id',
      );

  $$NotificationSuggestionsTableProcessedTableManager
  get notificationSuggestionsRefs {
    final manager =
        $$NotificationSuggestionsTableTableManager(
          $_db,
          $_db.notificationSuggestions,
        ).filter(
          (f) => f.chosenCategoryId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _notificationSuggestionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorHue => $composableBuilder(
    column: $table.colorHue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CategoryNature, CategoryNature, String>
  get nature => $composableBuilder(
    column: $table.nature,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get tracked => $composableBuilder(
    column: $table.tracked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SystemCategory?, SystemCategory, String>
  get systemKey => $composableBuilder(
    column: $table.systemKey,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> merchantRulesRefs(
    Expression<bool> Function($$MerchantRulesTableFilterComposer f) f,
  ) {
    final $$MerchantRulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchantRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantRulesTableFilterComposer(
            $db: $db,
            $table: $db.merchantRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> budgetsRefs(
    Expression<bool> Function($$BudgetsTableFilterComposer f) f,
  ) {
    final $$BudgetsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.budgets,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BudgetsTableFilterComposer(
            $db: $db,
            $table: $db.budgets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> notificationSuggestionsRefs(
    Expression<bool> Function($$NotificationSuggestionsTableFilterComposer f) f,
  ) {
    final $$NotificationSuggestionsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.notificationSuggestions,
          getReferencedColumn: (t) => t.chosenCategoryId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$NotificationSuggestionsTableFilterComposer(
                $db: $db,
                $table: $db.notificationSuggestions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorHue => $composableBuilder(
    column: $table.colorHue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nature => $composableBuilder(
    column: $table.nature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get tracked => $composableBuilder(
    column: $table.tracked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get systemKey => $composableBuilder(
    column: $table.systemKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get colorHue =>
      $composableBuilder(column: $table.colorHue, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CategoryNature, String> get nature =>
      $composableBuilder(column: $table.nature, builder: (column) => column);

  GeneratedColumn<bool> get tracked =>
      $composableBuilder(column: $table.tracked, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SystemCategory?, String> get systemKey =>
      $composableBuilder(column: $table.systemKey, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> merchantRulesRefs<T extends Object>(
    Expression<T> Function($$MerchantRulesTableAnnotationComposer a) f,
  ) {
    final $$MerchantRulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchantRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantRulesTableAnnotationComposer(
            $db: $db,
            $table: $db.merchantRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> budgetsRefs<T extends Object>(
    Expression<T> Function($$BudgetsTableAnnotationComposer a) f,
  ) {
    final $$BudgetsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.budgets,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BudgetsTableAnnotationComposer(
            $db: $db,
            $table: $db.budgets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> notificationSuggestionsRefs<T extends Object>(
    Expression<T> Function($$NotificationSuggestionsTableAnnotationComposer a)
    f,
  ) {
    final $$NotificationSuggestionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.notificationSuggestions,
          getReferencedColumn: (t) => t.chosenCategoryId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$NotificationSuggestionsTableAnnotationComposer(
                $db: $db,
                $table: $db.notificationSuggestions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          CategoryRow,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (CategoryRow, $$CategoriesTableReferences),
          CategoryRow,
          PrefetchHooks Function({
            bool transactionsRefs,
            bool merchantRulesRefs,
            bool budgetsRefs,
            bool notificationSuggestionsRefs,
          })
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<int?> colorHue = const Value.absent(),
                Value<CategoryNature> nature = const Value.absent(),
                Value<bool> tracked = const Value.absent(),
                Value<SystemCategory?> systemKey = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                icon: icon,
                colorHue: colorHue,
                nature: nature,
                tracked: tracked,
                systemKey: systemKey,
                archived: archived,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String icon,
                Value<int?> colorHue = const Value.absent(),
                required CategoryNature nature,
                Value<bool> tracked = const Value.absent(),
                Value<SystemCategory?> systemKey = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                colorHue: colorHue,
                nature: nature,
                tracked: tracked,
                systemKey: systemKey,
                archived: archived,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, CategoryRow>(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                transactionsRefs = false,
                merchantRulesRefs = false,
                budgetsRefs = false,
                notificationSuggestionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                    if (merchantRulesRefs) db.merchantRules,
                    if (budgetsRefs) db.budgets,
                    if (notificationSuggestionsRefs) db.notificationSuggestions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          CategoryRow,
                          $CategoriesTable,
                          TransactionRow,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                      if (merchantRulesRefs)
                        await $_getPrefetchedDataByColumns<
                          CategoryRow,
                          $CategoriesTable,
                          MerchantRuleRow,
                          $MerchantRulesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._merchantRulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).merchantRulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                      if (budgetsRefs)
                        await $_getPrefetchedDataByColumns<
                          CategoryRow,
                          $CategoriesTable,
                          BudgetRow,
                          $BudgetsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._budgetsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).budgetsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                      if (notificationSuggestionsRefs)
                        await $_getPrefetchedDataByColumns<
                          CategoryRow,
                          $CategoriesTable,
                          SuggestionRow,
                          $NotificationSuggestionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._notificationSuggestionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).notificationSuggestionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'chosen_category_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      CategoryRow,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (CategoryRow, $$CategoriesTableReferences),
      CategoryRow,
      PrefetchHooks Function({
        bool transactionsRefs,
        bool merchantRulesRefs,
        bool budgetsRefs,
        bool notificationSuggestionsRefs,
      })
    >;
typedef $$StatementsTableCreateCompanionBuilder =
    StatementsCompanion Function({
      required String id,
      required String accountId,
      required YearMonth referenceMonth,
      Value<DateTime?> closingDate,
      Value<DateTime?> dueDate,
      Value<int?> printedTotalCents,
      Value<int> rowid,
    });
typedef $$StatementsTableUpdateCompanionBuilder =
    StatementsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<YearMonth> referenceMonth,
      Value<DateTime?> closingDate,
      Value<DateTime?> dueDate,
      Value<int?> printedTotalCents,
      Value<int> rowid,
    });

final class $$StatementsTableReferences
    extends BaseReferences<_$AppDatabase, $StatementsTable, StatementRow> {
  $$StatementsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('statements__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ImportBatchesTable, List<ImportBatchRow>>
  _importBatchesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.importBatches,
    aliasName: 'statements__id__import_batches__statement_id',
  );

  $$ImportBatchesTableProcessedTableManager get importBatchesRefs {
    final manager = $$ImportBatchesTableTableManager(
      $_db,
      $_db.importBatches,
    ).filter((f) => f.statementId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_importBatchesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<TransactionRow>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'statements__id__transactions__statement_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.statementId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$StatementsTableFilterComposer
    extends Composer<_$AppDatabase, $StatementsTable> {
  $$StatementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<YearMonth, YearMonth, int>
  get referenceMonth => $composableBuilder(
    column: $table.referenceMonth,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get closingDate => $composableBuilder(
    column: $table.closingDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get printedTotalCents => $composableBuilder(
    column: $table.printedTotalCents,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> importBatchesRefs(
    Expression<bool> Function($$ImportBatchesTableFilterComposer f) f,
  ) {
    final $$ImportBatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.importBatches,
      getReferencedColumn: (t) => t.statementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportBatchesTableFilterComposer(
            $db: $db,
            $table: $db.importBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.statementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$StatementsTableOrderingComposer
    extends Composer<_$AppDatabase, $StatementsTable> {
  $$StatementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get referenceMonth => $composableBuilder(
    column: $table.referenceMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get closingDate => $composableBuilder(
    column: $table.closingDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get printedTotalCents => $composableBuilder(
    column: $table.printedTotalCents,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StatementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StatementsTable> {
  $$StatementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<YearMonth, int> get referenceMonth =>
      $composableBuilder(
        column: $table.referenceMonth,
        builder: (column) => column,
      );

  GeneratedColumn<DateTime> get closingDate => $composableBuilder(
    column: $table.closingDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<int> get printedTotalCents => $composableBuilder(
    column: $table.printedTotalCents,
    builder: (column) => column,
  );

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> importBatchesRefs<T extends Object>(
    Expression<T> Function($$ImportBatchesTableAnnotationComposer a) f,
  ) {
    final $$ImportBatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.importBatches,
      getReferencedColumn: (t) => t.statementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportBatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.importBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.statementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$StatementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StatementsTable,
          StatementRow,
          $$StatementsTableFilterComposer,
          $$StatementsTableOrderingComposer,
          $$StatementsTableAnnotationComposer,
          $$StatementsTableCreateCompanionBuilder,
          $$StatementsTableUpdateCompanionBuilder,
          (StatementRow, $$StatementsTableReferences),
          StatementRow,
          PrefetchHooks Function({
            bool accountId,
            bool importBatchesRefs,
            bool transactionsRefs,
          })
        > {
  $$StatementsTableTableManager(_$AppDatabase db, $StatementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StatementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StatementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StatementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<YearMonth> referenceMonth = const Value.absent(),
                Value<DateTime?> closingDate = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<int?> printedTotalCents = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StatementsCompanion(
                id: id,
                accountId: accountId,
                referenceMonth: referenceMonth,
                closingDate: closingDate,
                dueDate: dueDate,
                printedTotalCents: printedTotalCents,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required YearMonth referenceMonth,
                Value<DateTime?> closingDate = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<int?> printedTotalCents = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StatementsCompanion.insert(
                id: id,
                accountId: accountId,
                referenceMonth: referenceMonth,
                closingDate: closingDate,
                dueDate: dueDate,
                printedTotalCents: printedTotalCents,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StatementsTable, StatementRow>(table),
                  $$StatementsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                accountId = false,
                importBatchesRefs = false,
                transactionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (importBatchesRefs) db.importBatches,
                    if (transactionsRefs) db.transactions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.accountId,
                                    referencedTable: $$StatementsTableReferences
                                        ._accountIdTable(db),
                                    referencedColumn:
                                        $$StatementsTableReferences
                                            ._accountIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (importBatchesRefs)
                        await $_getPrefetchedDataByColumns<
                          StatementRow,
                          $StatementsTable,
                          ImportBatchRow,
                          $ImportBatchesTable
                        >(
                          currentTable: table,
                          referencedTable: $$StatementsTableReferences
                              ._importBatchesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StatementsTableReferences(
                                db,
                                table,
                                p0,
                              ).importBatchesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'statement_id',
                          typedResults: items,
                        ),
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          StatementRow,
                          $StatementsTable,
                          TransactionRow,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$StatementsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StatementsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'statement_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$StatementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StatementsTable,
      StatementRow,
      $$StatementsTableFilterComposer,
      $$StatementsTableOrderingComposer,
      $$StatementsTableAnnotationComposer,
      $$StatementsTableCreateCompanionBuilder,
      $$StatementsTableUpdateCompanionBuilder,
      (StatementRow, $$StatementsTableReferences),
      StatementRow,
      PrefetchHooks Function({
        bool accountId,
        bool importBatchesRefs,
        bool transactionsRefs,
      })
    >;
typedef $$ImportBatchesTableCreateCompanionBuilder =
    ImportBatchesCompanion Function({
      required String id,
      Value<String?> accountId,
      Value<String?> statementId,
      required String fileName,
      required String fileHash,
      required String format,
      required BatchStatus status,
      Value<DateTime?> periodStart,
      Value<DateTime?> periodEnd,
      Value<int> readCount,
      Value<int> ignoredCount,
      Value<String> ignoredLines,
      Value<int> wizardStep,
      Value<DateTime?> reconciledAt,
      required DateTime createdAt,
      Value<DateTime?> confirmedAt,
      Value<int> rowid,
    });
typedef $$ImportBatchesTableUpdateCompanionBuilder =
    ImportBatchesCompanion Function({
      Value<String> id,
      Value<String?> accountId,
      Value<String?> statementId,
      Value<String> fileName,
      Value<String> fileHash,
      Value<String> format,
      Value<BatchStatus> status,
      Value<DateTime?> periodStart,
      Value<DateTime?> periodEnd,
      Value<int> readCount,
      Value<int> ignoredCount,
      Value<String> ignoredLines,
      Value<int> wizardStep,
      Value<DateTime?> reconciledAt,
      Value<DateTime> createdAt,
      Value<DateTime?> confirmedAt,
      Value<int> rowid,
    });

final class $$ImportBatchesTableReferences
    extends BaseReferences<_$AppDatabase, $ImportBatchesTable, ImportBatchRow> {
  $$ImportBatchesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('import_batches__account_id__accounts__id');

  $$AccountsTableProcessedTableManager? get accountId {
    final $_column = $_itemColumn<String>('account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $StatementsTable _statementIdTable(_$AppDatabase db) =>
      db.statements.createAlias('import_batches__statement_id__statements__id');

  $$StatementsTableProcessedTableManager? get statementId {
    final $_column = $_itemColumn<String>('statement_id');
    if ($_column == null) return null;
    final manager = $$StatementsTableTableManager(
      $_db,
      $_db.statements,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_statementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<TransactionRow>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'import_batches__id__transactions__batch_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.batchId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ImportBatchesTableFilterComposer
    extends Composer<_$AppDatabase, $ImportBatchesTable> {
  $$ImportBatchesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileHash => $composableBuilder(
    column: $table.fileHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<BatchStatus, BatchStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get periodEnd => $composableBuilder(
    column: $table.periodEnd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get readCount => $composableBuilder(
    column: $table.readCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ignoredCount => $composableBuilder(
    column: $table.ignoredCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ignoredLines => $composableBuilder(
    column: $table.ignoredLines,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wizardStep => $composableBuilder(
    column: $table.wizardStep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reconciledAt => $composableBuilder(
    column: $table.reconciledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StatementsTableFilterComposer get statementId {
    final $$StatementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.statementId,
      referencedTable: $db.statements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatementsTableFilterComposer(
            $db: $db,
            $table: $db.statements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.batchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ImportBatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $ImportBatchesTable> {
  $$ImportBatchesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileHash => $composableBuilder(
    column: $table.fileHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get periodEnd => $composableBuilder(
    column: $table.periodEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get readCount => $composableBuilder(
    column: $table.readCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ignoredCount => $composableBuilder(
    column: $table.ignoredCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ignoredLines => $composableBuilder(
    column: $table.ignoredLines,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wizardStep => $composableBuilder(
    column: $table.wizardStep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reconciledAt => $composableBuilder(
    column: $table.reconciledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StatementsTableOrderingComposer get statementId {
    final $$StatementsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.statementId,
      referencedTable: $db.statements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatementsTableOrderingComposer(
            $db: $db,
            $table: $db.statements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ImportBatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ImportBatchesTable> {
  $$ImportBatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get fileHash =>
      $composableBuilder(column: $table.fileHash, builder: (column) => column);

  GeneratedColumn<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BatchStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get periodEnd =>
      $composableBuilder(column: $table.periodEnd, builder: (column) => column);

  GeneratedColumn<int> get readCount =>
      $composableBuilder(column: $table.readCount, builder: (column) => column);

  GeneratedColumn<int> get ignoredCount => $composableBuilder(
    column: $table.ignoredCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ignoredLines => $composableBuilder(
    column: $table.ignoredLines,
    builder: (column) => column,
  );

  GeneratedColumn<int> get wizardStep => $composableBuilder(
    column: $table.wizardStep,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get reconciledAt => $composableBuilder(
    column: $table.reconciledAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => column,
  );

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StatementsTableAnnotationComposer get statementId {
    final $$StatementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.statementId,
      referencedTable: $db.statements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatementsTableAnnotationComposer(
            $db: $db,
            $table: $db.statements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.batchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ImportBatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ImportBatchesTable,
          ImportBatchRow,
          $$ImportBatchesTableFilterComposer,
          $$ImportBatchesTableOrderingComposer,
          $$ImportBatchesTableAnnotationComposer,
          $$ImportBatchesTableCreateCompanionBuilder,
          $$ImportBatchesTableUpdateCompanionBuilder,
          (ImportBatchRow, $$ImportBatchesTableReferences),
          ImportBatchRow,
          PrefetchHooks Function({
            bool accountId,
            bool statementId,
            bool transactionsRefs,
          })
        > {
  $$ImportBatchesTableTableManager(_$AppDatabase db, $ImportBatchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ImportBatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ImportBatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ImportBatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> statementId = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<String> fileHash = const Value.absent(),
                Value<String> format = const Value.absent(),
                Value<BatchStatus> status = const Value.absent(),
                Value<DateTime?> periodStart = const Value.absent(),
                Value<DateTime?> periodEnd = const Value.absent(),
                Value<int> readCount = const Value.absent(),
                Value<int> ignoredCount = const Value.absent(),
                Value<String> ignoredLines = const Value.absent(),
                Value<int> wizardStep = const Value.absent(),
                Value<DateTime?> reconciledAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> confirmedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ImportBatchesCompanion(
                id: id,
                accountId: accountId,
                statementId: statementId,
                fileName: fileName,
                fileHash: fileHash,
                format: format,
                status: status,
                periodStart: periodStart,
                periodEnd: periodEnd,
                readCount: readCount,
                ignoredCount: ignoredCount,
                ignoredLines: ignoredLines,
                wizardStep: wizardStep,
                reconciledAt: reconciledAt,
                createdAt: createdAt,
                confirmedAt: confirmedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> accountId = const Value.absent(),
                Value<String?> statementId = const Value.absent(),
                required String fileName,
                required String fileHash,
                required String format,
                required BatchStatus status,
                Value<DateTime?> periodStart = const Value.absent(),
                Value<DateTime?> periodEnd = const Value.absent(),
                Value<int> readCount = const Value.absent(),
                Value<int> ignoredCount = const Value.absent(),
                Value<String> ignoredLines = const Value.absent(),
                Value<int> wizardStep = const Value.absent(),
                Value<DateTime?> reconciledAt = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> confirmedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ImportBatchesCompanion.insert(
                id: id,
                accountId: accountId,
                statementId: statementId,
                fileName: fileName,
                fileHash: fileHash,
                format: format,
                status: status,
                periodStart: periodStart,
                periodEnd: periodEnd,
                readCount: readCount,
                ignoredCount: ignoredCount,
                ignoredLines: ignoredLines,
                wizardStep: wizardStep,
                reconciledAt: reconciledAt,
                createdAt: createdAt,
                confirmedAt: confirmedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ImportBatchesTable, ImportBatchRow>(table),
                  $$ImportBatchesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                accountId = false,
                statementId = false,
                transactionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.accountId,
                                    referencedTable:
                                        $$ImportBatchesTableReferences
                                            ._accountIdTable(db),
                                    referencedColumn:
                                        $$ImportBatchesTableReferences
                                            ._accountIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (statementId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.statementId,
                                    referencedTable:
                                        $$ImportBatchesTableReferences
                                            ._statementIdTable(db),
                                    referencedColumn:
                                        $$ImportBatchesTableReferences
                                            ._statementIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          ImportBatchRow,
                          $ImportBatchesTable,
                          TransactionRow,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ImportBatchesTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ImportBatchesTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'batch_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ImportBatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ImportBatchesTable,
      ImportBatchRow,
      $$ImportBatchesTableFilterComposer,
      $$ImportBatchesTableOrderingComposer,
      $$ImportBatchesTableAnnotationComposer,
      $$ImportBatchesTableCreateCompanionBuilder,
      $$ImportBatchesTableUpdateCompanionBuilder,
      (ImportBatchRow, $$ImportBatchesTableReferences),
      ImportBatchRow,
      PrefetchHooks Function({
        bool accountId,
        bool statementId,
        bool transactionsRefs,
      })
    >;
typedef $$InstallmentGroupsTableCreateCompanionBuilder =
    InstallmentGroupsCompanion Function({
      required String id,
      required String accountId,
      required String cleanDescription,
      required int totalInstallments,
      required int installmentAmountCents,
      required DateTime purchaseDate,
      Value<int> rowid,
    });
typedef $$InstallmentGroupsTableUpdateCompanionBuilder =
    InstallmentGroupsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<String> cleanDescription,
      Value<int> totalInstallments,
      Value<int> installmentAmountCents,
      Value<DateTime> purchaseDate,
      Value<int> rowid,
    });

final class $$InstallmentGroupsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $InstallmentGroupsTable,
          InstallmentGroupRow
        > {
  $$InstallmentGroupsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('installment_groups__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<TransactionRow>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'installment_groups__id__transactions__installment_group_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager($_db, $_db.transactions)
        .filter(
          (f) => f.installmentGroupId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$InstallmentGroupsTableFilterComposer
    extends Composer<_$AppDatabase, $InstallmentGroupsTable> {
  $$InstallmentGroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cleanDescription => $composableBuilder(
    column: $table.cleanDescription,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalInstallments => $composableBuilder(
    column: $table.totalInstallments,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get installmentAmountCents => $composableBuilder(
    column: $table.installmentAmountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get purchaseDate => $composableBuilder(
    column: $table.purchaseDate,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.installmentGroupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$InstallmentGroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $InstallmentGroupsTable> {
  $$InstallmentGroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cleanDescription => $composableBuilder(
    column: $table.cleanDescription,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalInstallments => $composableBuilder(
    column: $table.totalInstallments,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get installmentAmountCents => $composableBuilder(
    column: $table.installmentAmountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get purchaseDate => $composableBuilder(
    column: $table.purchaseDate,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InstallmentGroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InstallmentGroupsTable> {
  $$InstallmentGroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get cleanDescription => $composableBuilder(
    column: $table.cleanDescription,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalInstallments => $composableBuilder(
    column: $table.totalInstallments,
    builder: (column) => column,
  );

  GeneratedColumn<int> get installmentAmountCents => $composableBuilder(
    column: $table.installmentAmountCents,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get purchaseDate => $composableBuilder(
    column: $table.purchaseDate,
    builder: (column) => column,
  );

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.installmentGroupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$InstallmentGroupsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InstallmentGroupsTable,
          InstallmentGroupRow,
          $$InstallmentGroupsTableFilterComposer,
          $$InstallmentGroupsTableOrderingComposer,
          $$InstallmentGroupsTableAnnotationComposer,
          $$InstallmentGroupsTableCreateCompanionBuilder,
          $$InstallmentGroupsTableUpdateCompanionBuilder,
          (InstallmentGroupRow, $$InstallmentGroupsTableReferences),
          InstallmentGroupRow,
          PrefetchHooks Function({bool accountId, bool transactionsRefs})
        > {
  $$InstallmentGroupsTableTableManager(
    _$AppDatabase db,
    $InstallmentGroupsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InstallmentGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InstallmentGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InstallmentGroupsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> cleanDescription = const Value.absent(),
                Value<int> totalInstallments = const Value.absent(),
                Value<int> installmentAmountCents = const Value.absent(),
                Value<DateTime> purchaseDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstallmentGroupsCompanion(
                id: id,
                accountId: accountId,
                cleanDescription: cleanDescription,
                totalInstallments: totalInstallments,
                installmentAmountCents: installmentAmountCents,
                purchaseDate: purchaseDate,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String cleanDescription,
                required int totalInstallments,
                required int installmentAmountCents,
                required DateTime purchaseDate,
                Value<int> rowid = const Value.absent(),
              }) => InstallmentGroupsCompanion.insert(
                id: id,
                accountId: accountId,
                cleanDescription: cleanDescription,
                totalInstallments: totalInstallments,
                installmentAmountCents: installmentAmountCents,
                purchaseDate: purchaseDate,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InstallmentGroupsTable, InstallmentGroupRow>(
                    table,
                  ),
                  $$InstallmentGroupsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({accountId = false, transactionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.accountId,
                                    referencedTable:
                                        $$InstallmentGroupsTableReferences
                                            ._accountIdTable(db),
                                    referencedColumn:
                                        $$InstallmentGroupsTableReferences
                                            ._accountIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          InstallmentGroupRow,
                          $InstallmentGroupsTable,
                          TransactionRow,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$InstallmentGroupsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$InstallmentGroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'installment_group_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$InstallmentGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InstallmentGroupsTable,
      InstallmentGroupRow,
      $$InstallmentGroupsTableFilterComposer,
      $$InstallmentGroupsTableOrderingComposer,
      $$InstallmentGroupsTableAnnotationComposer,
      $$InstallmentGroupsTableCreateCompanionBuilder,
      $$InstallmentGroupsTableUpdateCompanionBuilder,
      (InstallmentGroupRow, $$InstallmentGroupsTableReferences),
      InstallmentGroupRow,
      PrefetchHooks Function({bool accountId, bool transactionsRefs})
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      required String id,
      required String accountId,
      Value<String?> statementId,
      Value<String?> batchId,
      required TransactionOrigin origin,
      required DateTime purchaseDate,
      required YearMonth competence,
      Value<String?> originalDescription,
      required String cleanDescription,
      required int amountCents,
      required TransactionType type,
      Value<String?> categoryId,
      Value<bool> ownTransfer,
      Value<String?> installmentGroupId,
      Value<int?> installmentNumber,
      Value<int?> installmentTotal,
      Value<String?> originalCurrency,
      Value<int?> originalAmountCents,
      required RecordStatus recordStatus,
      Value<bool> includedInBatch,
      Value<DedupFlag> duplicateFlag,
      Value<String?> duplicateOfId,
      Value<ReconciliationStatus?> reconciliationStatus,
      Value<String?> reconciledWithId,
      Value<PairKind?> pairKind,
      Value<bool> pairDeclined,
      Value<String?> dedupHash,
      Value<String?> note,
      Value<int> othersCents,
      Value<bool> sharesOneOff,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<String?> statementId,
      Value<String?> batchId,
      Value<TransactionOrigin> origin,
      Value<DateTime> purchaseDate,
      Value<YearMonth> competence,
      Value<String?> originalDescription,
      Value<String> cleanDescription,
      Value<int> amountCents,
      Value<TransactionType> type,
      Value<String?> categoryId,
      Value<bool> ownTransfer,
      Value<String?> installmentGroupId,
      Value<int?> installmentNumber,
      Value<int?> installmentTotal,
      Value<String?> originalCurrency,
      Value<int?> originalAmountCents,
      Value<RecordStatus> recordStatus,
      Value<bool> includedInBatch,
      Value<DedupFlag> duplicateFlag,
      Value<String?> duplicateOfId,
      Value<ReconciliationStatus?> reconciliationStatus,
      Value<String?> reconciledWithId,
      Value<PairKind?> pairKind,
      Value<bool> pairDeclined,
      Value<String?> dedupHash,
      Value<String?> note,
      Value<int> othersCents,
      Value<bool> sharesOneOff,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$TransactionsTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionsTable, TransactionRow> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('transactions__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $StatementsTable _statementIdTable(_$AppDatabase db) =>
      db.statements.createAlias('transactions__statement_id__statements__id');

  $$StatementsTableProcessedTableManager? get statementId {
    final $_column = $_itemColumn<String>('statement_id');
    if ($_column == null) return null;
    final manager = $$StatementsTableTableManager(
      $_db,
      $_db.statements,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_statementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ImportBatchesTable _batchIdTable(_$AppDatabase db) => db.importBatches
      .createAlias('transactions__batch_id__import_batches__id');

  $$ImportBatchesTableProcessedTableManager? get batchId {
    final $_column = $_itemColumn<String>('batch_id');
    if ($_column == null) return null;
    final manager = $$ImportBatchesTableTableManager(
      $_db,
      $_db.importBatches,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_batchIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('transactions__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<String>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $InstallmentGroupsTable _installmentGroupIdTable(_$AppDatabase db) =>
      db.installmentGroups.createAlias(
        'transactions__installment_group_id__installment_groups__id',
      );

  $$InstallmentGroupsTableProcessedTableManager? get installmentGroupId {
    final $_column = $_itemColumn<String>('installment_group_id');
    if ($_column == null) return null;
    final manager = $$InstallmentGroupsTableTableManager(
      $_db,
      $_db.installmentGroups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_installmentGroupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionSharesTable, List<TransactionShareRow>>
  _transactionSharesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionShares,
        aliasName: 'transactions__id__transaction_shares__transaction_id',
      );

  $$TransactionSharesTableProcessedTableManager get transactionSharesRefs {
    final manager = $$TransactionSharesTableTableManager(
      $_db,
      $_db.transactionShares,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionSharesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TransactionOrigin, TransactionOrigin, String>
  get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get purchaseDate => $composableBuilder(
    column: $table.purchaseDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<YearMonth, YearMonth, int> get competence =>
      $composableBuilder(
        column: $table.competence,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get originalDescription => $composableBuilder(
    column: $table.originalDescription,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cleanDescription => $composableBuilder(
    column: $table.cleanDescription,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TransactionType, TransactionType, String>
  get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get ownTransfer => $composableBuilder(
    column: $table.ownTransfer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get installmentNumber => $composableBuilder(
    column: $table.installmentNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get installmentTotal => $composableBuilder(
    column: $table.installmentTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalCurrency => $composableBuilder(
    column: $table.originalCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get originalAmountCents => $composableBuilder(
    column: $table.originalAmountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RecordStatus, RecordStatus, String>
  get recordStatus => $composableBuilder(
    column: $table.recordStatus,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get includedInBatch => $composableBuilder(
    column: $table.includedInBatch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DedupFlag, DedupFlag, String>
  get duplicateFlag => $composableBuilder(
    column: $table.duplicateFlag,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get duplicateOfId => $composableBuilder(
    column: $table.duplicateOfId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    ReconciliationStatus?,
    ReconciliationStatus,
    String
  >
  get reconciliationStatus => $composableBuilder(
    column: $table.reconciliationStatus,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get reconciledWithId => $composableBuilder(
    column: $table.reconciledWithId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PairKind?, PairKind, String> get pairKind =>
      $composableBuilder(
        column: $table.pairKind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get pairDeclined => $composableBuilder(
    column: $table.pairDeclined,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dedupHash => $composableBuilder(
    column: $table.dedupHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get othersCents => $composableBuilder(
    column: $table.othersCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sharesOneOff => $composableBuilder(
    column: $table.sharesOneOff,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StatementsTableFilterComposer get statementId {
    final $$StatementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.statementId,
      referencedTable: $db.statements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatementsTableFilterComposer(
            $db: $db,
            $table: $db.statements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ImportBatchesTableFilterComposer get batchId {
    final $$ImportBatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.importBatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportBatchesTableFilterComposer(
            $db: $db,
            $table: $db.importBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InstallmentGroupsTableFilterComposer get installmentGroupId {
    final $$InstallmentGroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.installmentGroupId,
      referencedTable: $db.installmentGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentGroupsTableFilterComposer(
            $db: $db,
            $table: $db.installmentGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionSharesRefs(
    Expression<bool> Function($$TransactionSharesTableFilterComposer f) f,
  ) {
    final $$TransactionSharesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionShares,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionSharesTableFilterComposer(
            $db: $db,
            $table: $db.transactionShares,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get purchaseDate => $composableBuilder(
    column: $table.purchaseDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get competence => $composableBuilder(
    column: $table.competence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalDescription => $composableBuilder(
    column: $table.originalDescription,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cleanDescription => $composableBuilder(
    column: $table.cleanDescription,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ownTransfer => $composableBuilder(
    column: $table.ownTransfer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get installmentNumber => $composableBuilder(
    column: $table.installmentNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get installmentTotal => $composableBuilder(
    column: $table.installmentTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalCurrency => $composableBuilder(
    column: $table.originalCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get originalAmountCents => $composableBuilder(
    column: $table.originalAmountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordStatus => $composableBuilder(
    column: $table.recordStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get includedInBatch => $composableBuilder(
    column: $table.includedInBatch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get duplicateFlag => $composableBuilder(
    column: $table.duplicateFlag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get duplicateOfId => $composableBuilder(
    column: $table.duplicateOfId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reconciliationStatus => $composableBuilder(
    column: $table.reconciliationStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reconciledWithId => $composableBuilder(
    column: $table.reconciledWithId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pairKind => $composableBuilder(
    column: $table.pairKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pairDeclined => $composableBuilder(
    column: $table.pairDeclined,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dedupHash => $composableBuilder(
    column: $table.dedupHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get othersCents => $composableBuilder(
    column: $table.othersCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sharesOneOff => $composableBuilder(
    column: $table.sharesOneOff,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StatementsTableOrderingComposer get statementId {
    final $$StatementsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.statementId,
      referencedTable: $db.statements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatementsTableOrderingComposer(
            $db: $db,
            $table: $db.statements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ImportBatchesTableOrderingComposer get batchId {
    final $$ImportBatchesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.importBatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportBatchesTableOrderingComposer(
            $db: $db,
            $table: $db.importBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InstallmentGroupsTableOrderingComposer get installmentGroupId {
    final $$InstallmentGroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.installmentGroupId,
      referencedTable: $db.installmentGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentGroupsTableOrderingComposer(
            $db: $db,
            $table: $db.installmentGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TransactionOrigin, String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<DateTime> get purchaseDate => $composableBuilder(
    column: $table.purchaseDate,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<YearMonth, int> get competence =>
      $composableBuilder(
        column: $table.competence,
        builder: (column) => column,
      );

  GeneratedColumn<String> get originalDescription => $composableBuilder(
    column: $table.originalDescription,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cleanDescription => $composableBuilder(
    column: $table.cleanDescription,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<TransactionType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<bool> get ownTransfer => $composableBuilder(
    column: $table.ownTransfer,
    builder: (column) => column,
  );

  GeneratedColumn<int> get installmentNumber => $composableBuilder(
    column: $table.installmentNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get installmentTotal => $composableBuilder(
    column: $table.installmentTotal,
    builder: (column) => column,
  );

  GeneratedColumn<String> get originalCurrency => $composableBuilder(
    column: $table.originalCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<int> get originalAmountCents => $composableBuilder(
    column: $table.originalAmountCents,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<RecordStatus, String> get recordStatus =>
      $composableBuilder(
        column: $table.recordStatus,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get includedInBatch => $composableBuilder(
    column: $table.includedInBatch,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DedupFlag, String> get duplicateFlag =>
      $composableBuilder(
        column: $table.duplicateFlag,
        builder: (column) => column,
      );

  GeneratedColumn<String> get duplicateOfId => $composableBuilder(
    column: $table.duplicateOfId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ReconciliationStatus?, String>
  get reconciliationStatus => $composableBuilder(
    column: $table.reconciliationStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reconciledWithId => $composableBuilder(
    column: $table.reconciledWithId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<PairKind?, String> get pairKind =>
      $composableBuilder(column: $table.pairKind, builder: (column) => column);

  GeneratedColumn<bool> get pairDeclined => $composableBuilder(
    column: $table.pairDeclined,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dedupHash =>
      $composableBuilder(column: $table.dedupHash, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get othersCents => $composableBuilder(
    column: $table.othersCents,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get sharesOneOff => $composableBuilder(
    column: $table.sharesOneOff,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StatementsTableAnnotationComposer get statementId {
    final $$StatementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.statementId,
      referencedTable: $db.statements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatementsTableAnnotationComposer(
            $db: $db,
            $table: $db.statements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ImportBatchesTableAnnotationComposer get batchId {
    final $$ImportBatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.importBatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportBatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.importBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InstallmentGroupsTableAnnotationComposer get installmentGroupId {
    final $$InstallmentGroupsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.installmentGroupId,
          referencedTable: $db.installmentGroups,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InstallmentGroupsTableAnnotationComposer(
                $db: $db,
                $table: $db.installmentGroups,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  Expression<T> transactionSharesRefs<T extends Object>(
    Expression<T> Function($$TransactionSharesTableAnnotationComposer a) f,
  ) {
    final $$TransactionSharesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionShares,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionSharesTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionShares,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          TransactionRow,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (TransactionRow, $$TransactionsTableReferences),
          TransactionRow,
          PrefetchHooks Function({
            bool accountId,
            bool statementId,
            bool batchId,
            bool categoryId,
            bool installmentGroupId,
            bool transactionSharesRefs,
          })
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String?> statementId = const Value.absent(),
                Value<String?> batchId = const Value.absent(),
                Value<TransactionOrigin> origin = const Value.absent(),
                Value<DateTime> purchaseDate = const Value.absent(),
                Value<YearMonth> competence = const Value.absent(),
                Value<String?> originalDescription = const Value.absent(),
                Value<String> cleanDescription = const Value.absent(),
                Value<int> amountCents = const Value.absent(),
                Value<TransactionType> type = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<bool> ownTransfer = const Value.absent(),
                Value<String?> installmentGroupId = const Value.absent(),
                Value<int?> installmentNumber = const Value.absent(),
                Value<int?> installmentTotal = const Value.absent(),
                Value<String?> originalCurrency = const Value.absent(),
                Value<int?> originalAmountCents = const Value.absent(),
                Value<RecordStatus> recordStatus = const Value.absent(),
                Value<bool> includedInBatch = const Value.absent(),
                Value<DedupFlag> duplicateFlag = const Value.absent(),
                Value<String?> duplicateOfId = const Value.absent(),
                Value<ReconciliationStatus?> reconciliationStatus =
                    const Value.absent(),
                Value<String?> reconciledWithId = const Value.absent(),
                Value<PairKind?> pairKind = const Value.absent(),
                Value<bool> pairDeclined = const Value.absent(),
                Value<String?> dedupHash = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> othersCents = const Value.absent(),
                Value<bool> sharesOneOff = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                accountId: accountId,
                statementId: statementId,
                batchId: batchId,
                origin: origin,
                purchaseDate: purchaseDate,
                competence: competence,
                originalDescription: originalDescription,
                cleanDescription: cleanDescription,
                amountCents: amountCents,
                type: type,
                categoryId: categoryId,
                ownTransfer: ownTransfer,
                installmentGroupId: installmentGroupId,
                installmentNumber: installmentNumber,
                installmentTotal: installmentTotal,
                originalCurrency: originalCurrency,
                originalAmountCents: originalAmountCents,
                recordStatus: recordStatus,
                includedInBatch: includedInBatch,
                duplicateFlag: duplicateFlag,
                duplicateOfId: duplicateOfId,
                reconciliationStatus: reconciliationStatus,
                reconciledWithId: reconciledWithId,
                pairKind: pairKind,
                pairDeclined: pairDeclined,
                dedupHash: dedupHash,
                note: note,
                othersCents: othersCents,
                sharesOneOff: sharesOneOff,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                Value<String?> statementId = const Value.absent(),
                Value<String?> batchId = const Value.absent(),
                required TransactionOrigin origin,
                required DateTime purchaseDate,
                required YearMonth competence,
                Value<String?> originalDescription = const Value.absent(),
                required String cleanDescription,
                required int amountCents,
                required TransactionType type,
                Value<String?> categoryId = const Value.absent(),
                Value<bool> ownTransfer = const Value.absent(),
                Value<String?> installmentGroupId = const Value.absent(),
                Value<int?> installmentNumber = const Value.absent(),
                Value<int?> installmentTotal = const Value.absent(),
                Value<String?> originalCurrency = const Value.absent(),
                Value<int?> originalAmountCents = const Value.absent(),
                required RecordStatus recordStatus,
                Value<bool> includedInBatch = const Value.absent(),
                Value<DedupFlag> duplicateFlag = const Value.absent(),
                Value<String?> duplicateOfId = const Value.absent(),
                Value<ReconciliationStatus?> reconciliationStatus =
                    const Value.absent(),
                Value<String?> reconciledWithId = const Value.absent(),
                Value<PairKind?> pairKind = const Value.absent(),
                Value<bool> pairDeclined = const Value.absent(),
                Value<String?> dedupHash = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> othersCents = const Value.absent(),
                Value<bool> sharesOneOff = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                accountId: accountId,
                statementId: statementId,
                batchId: batchId,
                origin: origin,
                purchaseDate: purchaseDate,
                competence: competence,
                originalDescription: originalDescription,
                cleanDescription: cleanDescription,
                amountCents: amountCents,
                type: type,
                categoryId: categoryId,
                ownTransfer: ownTransfer,
                installmentGroupId: installmentGroupId,
                installmentNumber: installmentNumber,
                installmentTotal: installmentTotal,
                originalCurrency: originalCurrency,
                originalAmountCents: originalAmountCents,
                recordStatus: recordStatus,
                includedInBatch: includedInBatch,
                duplicateFlag: duplicateFlag,
                duplicateOfId: duplicateOfId,
                reconciliationStatus: reconciliationStatus,
                reconciledWithId: reconciledWithId,
                pairKind: pairKind,
                pairDeclined: pairDeclined,
                dedupHash: dedupHash,
                note: note,
                othersCents: othersCents,
                sharesOneOff: sharesOneOff,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionsTable, TransactionRow>(table),
                  $$TransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                accountId = false,
                statementId = false,
                batchId = false,
                categoryId = false,
                installmentGroupId = false,
                transactionSharesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionSharesRefs) db.transactionShares,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.accountId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._accountIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._accountIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (statementId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.statementId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._statementIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._statementIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (batchId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.batchId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._batchIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._batchIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (categoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.categoryId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._categoryIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._categoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (installmentGroupId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.installmentGroupId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._installmentGroupIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._installmentGroupIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionSharesRefs)
                        await $_getPrefetchedDataByColumns<
                          TransactionRow,
                          $TransactionsTable,
                          TransactionShareRow,
                          $TransactionSharesTable
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._transactionSharesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionSharesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      TransactionRow,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (TransactionRow, $$TransactionsTableReferences),
      TransactionRow,
      PrefetchHooks Function({
        bool accountId,
        bool statementId,
        bool batchId,
        bool categoryId,
        bool installmentGroupId,
        bool transactionSharesRefs,
      })
    >;
typedef $$PeopleTableCreateCompanionBuilder =
    PeopleCompanion Function({
      required String id,
      required String name,
      Value<bool> archived,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$PeopleTableUpdateCompanionBuilder =
    PeopleCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<bool> archived,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$PeopleTableReferences
    extends BaseReferences<_$AppDatabase, $PeopleTable, PersonRow> {
  $$PeopleTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionSharesTable, List<TransactionShareRow>>
  _transactionSharesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionShares,
        aliasName: 'people__id__transaction_shares__person_id',
      );

  $$TransactionSharesTableProcessedTableManager get transactionSharesRefs {
    final manager = $$TransactionSharesTableTableManager(
      $_db,
      $_db.transactionShares,
    ).filter((f) => f.personId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionSharesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PeopleTableFilterComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> transactionSharesRefs(
    Expression<bool> Function($$TransactionSharesTableFilterComposer f) f,
  ) {
    final $$TransactionSharesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionShares,
      getReferencedColumn: (t) => t.personId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionSharesTableFilterComposer(
            $db: $db,
            $table: $db.transactionShares,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PeopleTableOrderingComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PeopleTableAnnotationComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> transactionSharesRefs<T extends Object>(
    Expression<T> Function($$TransactionSharesTableAnnotationComposer a) f,
  ) {
    final $$TransactionSharesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionShares,
          getReferencedColumn: (t) => t.personId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionSharesTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionShares,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PeopleTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PeopleTable,
          PersonRow,
          $$PeopleTableFilterComposer,
          $$PeopleTableOrderingComposer,
          $$PeopleTableAnnotationComposer,
          $$PeopleTableCreateCompanionBuilder,
          $$PeopleTableUpdateCompanionBuilder,
          (PersonRow, $$PeopleTableReferences),
          PersonRow,
          PrefetchHooks Function({bool transactionSharesRefs})
        > {
  $$PeopleTableTableManager(_$AppDatabase db, $PeopleTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeopleTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeopleTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeopleTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeopleCompanion(
                id: id,
                name: name,
                archived: archived,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<bool> archived = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PeopleCompanion.insert(
                id: id,
                name: name,
                archived: archived,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PeopleTable, PersonRow>(table),
                  $$PeopleTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionSharesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (transactionSharesRefs) db.transactionShares,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (transactionSharesRefs)
                    await $_getPrefetchedDataByColumns<
                      PersonRow,
                      $PeopleTable,
                      TransactionShareRow,
                      $TransactionSharesTable
                    >(
                      currentTable: table,
                      referencedTable: $$PeopleTableReferences
                          ._transactionSharesRefsTable(db),
                      managerFromTypedResult: (p0) => $$PeopleTableReferences(
                        db,
                        table,
                        p0,
                      ).transactionSharesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'person_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PeopleTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PeopleTable,
      PersonRow,
      $$PeopleTableFilterComposer,
      $$PeopleTableOrderingComposer,
      $$PeopleTableAnnotationComposer,
      $$PeopleTableCreateCompanionBuilder,
      $$PeopleTableUpdateCompanionBuilder,
      (PersonRow, $$PeopleTableReferences),
      PersonRow,
      PrefetchHooks Function({bool transactionSharesRefs})
    >;
typedef $$TransactionSharesTableCreateCompanionBuilder =
    TransactionSharesCompanion Function({
      required String transactionId,
      required String personId,
      required int amountCents,
      Value<int> rowid,
    });
typedef $$TransactionSharesTableUpdateCompanionBuilder =
    TransactionSharesCompanion Function({
      Value<String> transactionId,
      Value<String> personId,
      Value<int> amountCents,
      Value<int> rowid,
    });

final class $$TransactionSharesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TransactionSharesTable,
          TransactionShareRow
        > {
  $$TransactionSharesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) => db
      .transactions
      .createAlias('transaction_shares__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<String>('transaction_id')!;

    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PeopleTable _personIdTable(_$AppDatabase db) =>
      db.people.createAlias('transaction_shares__person_id__people__id');

  $$PeopleTableProcessedTableManager get personId {
    final $_column = $_itemColumn<String>('person_id')!;

    final manager = $$PeopleTableTableManager(
      $_db,
      $_db.people,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionSharesTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionSharesTable> {
  $$TransactionSharesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableFilterComposer get personId {
    final $$PeopleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableFilterComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSharesTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionSharesTable> {
  $$TransactionSharesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableOrderingComposer get personId {
    final $$PeopleTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableOrderingComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSharesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionSharesTable> {
  $$TransactionSharesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableAnnotationComposer get personId {
    final $$PeopleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableAnnotationComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSharesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionSharesTable,
          TransactionShareRow,
          $$TransactionSharesTableFilterComposer,
          $$TransactionSharesTableOrderingComposer,
          $$TransactionSharesTableAnnotationComposer,
          $$TransactionSharesTableCreateCompanionBuilder,
          $$TransactionSharesTableUpdateCompanionBuilder,
          (TransactionShareRow, $$TransactionSharesTableReferences),
          TransactionShareRow,
          PrefetchHooks Function({bool transactionId, bool personId})
        > {
  $$TransactionSharesTableTableManager(
    _$AppDatabase db,
    $TransactionSharesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionSharesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionSharesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionSharesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> transactionId = const Value.absent(),
                Value<String> personId = const Value.absent(),
                Value<int> amountCents = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionSharesCompanion(
                transactionId: transactionId,
                personId: personId,
                amountCents: amountCents,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String transactionId,
                required String personId,
                required int amountCents,
                Value<int> rowid = const Value.absent(),
              }) => TransactionSharesCompanion.insert(
                transactionId: transactionId,
                personId: personId,
                amountCents: amountCents,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionSharesTable, TransactionShareRow>(
                    table,
                  ),
                  $$TransactionSharesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionId = false, personId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (transactionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.transactionId,
                                referencedTable:
                                    $$TransactionSharesTableReferences
                                        ._transactionIdTable(db),
                                referencedColumn:
                                    $$TransactionSharesTableReferences
                                        ._transactionIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (personId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.personId,
                                referencedTable:
                                    $$TransactionSharesTableReferences
                                        ._personIdTable(db),
                                referencedColumn:
                                    $$TransactionSharesTableReferences
                                        ._personIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TransactionSharesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionSharesTable,
      TransactionShareRow,
      $$TransactionSharesTableFilterComposer,
      $$TransactionSharesTableOrderingComposer,
      $$TransactionSharesTableAnnotationComposer,
      $$TransactionSharesTableCreateCompanionBuilder,
      $$TransactionSharesTableUpdateCompanionBuilder,
      (TransactionShareRow, $$TransactionSharesTableReferences),
      TransactionShareRow,
      PrefetchHooks Function({bool transactionId, bool personId})
    >;
typedef $$MerchantRulesTableCreateCompanionBuilder =
    MerchantRulesCompanion Function({
      required String id,
      required String pattern,
      required RuleMatchType matchType,
      Value<String?> cleanName,
      Value<String?> categoryId,
      required RuleOrigin origin,
      Value<int> priority,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$MerchantRulesTableUpdateCompanionBuilder =
    MerchantRulesCompanion Function({
      Value<String> id,
      Value<String> pattern,
      Value<RuleMatchType> matchType,
      Value<String?> cleanName,
      Value<String?> categoryId,
      Value<RuleOrigin> origin,
      Value<int> priority,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$MerchantRulesTableReferences
    extends
        BaseReferences<_$AppDatabase, $MerchantRulesTable, MerchantRuleRow> {
  $$MerchantRulesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('merchant_rules__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<String>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MerchantRulesTableFilterComposer
    extends Composer<_$AppDatabase, $MerchantRulesTable> {
  $$MerchantRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RuleMatchType, RuleMatchType, String>
  get matchType => $composableBuilder(
    column: $table.matchType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get cleanName => $composableBuilder(
    column: $table.cleanName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RuleOrigin, RuleOrigin, String> get origin =>
      $composableBuilder(
        column: $table.origin,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $MerchantRulesTable> {
  $$MerchantRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get matchType => $composableBuilder(
    column: $table.matchType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cleanName => $composableBuilder(
    column: $table.cleanName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MerchantRulesTable> {
  $$MerchantRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pattern =>
      $composableBuilder(column: $table.pattern, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RuleMatchType, String> get matchType =>
      $composableBuilder(column: $table.matchType, builder: (column) => column);

  GeneratedColumn<String> get cleanName =>
      $composableBuilder(column: $table.cleanName, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RuleOrigin, String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MerchantRulesTable,
          MerchantRuleRow,
          $$MerchantRulesTableFilterComposer,
          $$MerchantRulesTableOrderingComposer,
          $$MerchantRulesTableAnnotationComposer,
          $$MerchantRulesTableCreateCompanionBuilder,
          $$MerchantRulesTableUpdateCompanionBuilder,
          (MerchantRuleRow, $$MerchantRulesTableReferences),
          MerchantRuleRow,
          PrefetchHooks Function({bool categoryId})
        > {
  $$MerchantRulesTableTableManager(_$AppDatabase db, $MerchantRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MerchantRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MerchantRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MerchantRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> pattern = const Value.absent(),
                Value<RuleMatchType> matchType = const Value.absent(),
                Value<String?> cleanName = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<RuleOrigin> origin = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MerchantRulesCompanion(
                id: id,
                pattern: pattern,
                matchType: matchType,
                cleanName: cleanName,
                categoryId: categoryId,
                origin: origin,
                priority: priority,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String pattern,
                required RuleMatchType matchType,
                Value<String?> cleanName = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                required RuleOrigin origin,
                Value<int> priority = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => MerchantRulesCompanion.insert(
                id: id,
                pattern: pattern,
                matchType: matchType,
                cleanName: cleanName,
                categoryId: categoryId,
                origin: origin,
                priority: priority,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MerchantRulesTable, MerchantRuleRow>(table),
                  $$MerchantRulesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.categoryId,
                                referencedTable: $$MerchantRulesTableReferences
                                    ._categoryIdTable(db),
                                referencedColumn: $$MerchantRulesTableReferences
                                    ._categoryIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MerchantRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MerchantRulesTable,
      MerchantRuleRow,
      $$MerchantRulesTableFilterComposer,
      $$MerchantRulesTableOrderingComposer,
      $$MerchantRulesTableAnnotationComposer,
      $$MerchantRulesTableCreateCompanionBuilder,
      $$MerchantRulesTableUpdateCompanionBuilder,
      (MerchantRuleRow, $$MerchantRulesTableReferences),
      MerchantRuleRow,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$BudgetsTableCreateCompanionBuilder =
    BudgetsCompanion Function({
      required String id,
      required String categoryId,
      required BudgetKind kind,
      Value<int?> basisPoints,
      Value<int?> amountCents,
      required YearMonth validFrom,
      Value<YearMonth?> validUntil,
      Value<int> rowid,
    });
typedef $$BudgetsTableUpdateCompanionBuilder =
    BudgetsCompanion Function({
      Value<String> id,
      Value<String> categoryId,
      Value<BudgetKind> kind,
      Value<int?> basisPoints,
      Value<int?> amountCents,
      Value<YearMonth> validFrom,
      Value<YearMonth?> validUntil,
      Value<int> rowid,
    });

final class $$BudgetsTableReferences
    extends BaseReferences<_$AppDatabase, $BudgetsTable, BudgetRow> {
  $$BudgetsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('budgets__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$BudgetsTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<BudgetKind, BudgetKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get basisPoints => $composableBuilder(
    column: $table.basisPoints,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<YearMonth, YearMonth, int> get validFrom =>
      $composableBuilder(
        column: $table.validFrom,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<YearMonth?, YearMonth, int> get validUntil =>
      $composableBuilder(
        column: $table.validUntil,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get basisPoints => $composableBuilder(
    column: $table.basisPoints,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validUntil => $composableBuilder(
    column: $table.validUntil,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BudgetKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get basisPoints => $composableBuilder(
    column: $table.basisPoints,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<YearMonth, int> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumnWithTypeConverter<YearMonth?, int> get validUntil =>
      $composableBuilder(
        column: $table.validUntil,
        builder: (column) => column,
      );

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetsTable,
          BudgetRow,
          $$BudgetsTableFilterComposer,
          $$BudgetsTableOrderingComposer,
          $$BudgetsTableAnnotationComposer,
          $$BudgetsTableCreateCompanionBuilder,
          $$BudgetsTableUpdateCompanionBuilder,
          (BudgetRow, $$BudgetsTableReferences),
          BudgetRow,
          PrefetchHooks Function({bool categoryId})
        > {
  $$BudgetsTableTableManager(_$AppDatabase db, $BudgetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<BudgetKind> kind = const Value.absent(),
                Value<int?> basisPoints = const Value.absent(),
                Value<int?> amountCents = const Value.absent(),
                Value<YearMonth> validFrom = const Value.absent(),
                Value<YearMonth?> validUntil = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetsCompanion(
                id: id,
                categoryId: categoryId,
                kind: kind,
                basisPoints: basisPoints,
                amountCents: amountCents,
                validFrom: validFrom,
                validUntil: validUntil,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String categoryId,
                required BudgetKind kind,
                Value<int?> basisPoints = const Value.absent(),
                Value<int?> amountCents = const Value.absent(),
                required YearMonth validFrom,
                Value<YearMonth?> validUntil = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetsCompanion.insert(
                id: id,
                categoryId: categoryId,
                kind: kind,
                basisPoints: basisPoints,
                amountCents: amountCents,
                validFrom: validFrom,
                validUntil: validUntil,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BudgetsTable, BudgetRow>(table),
                  $$BudgetsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.categoryId,
                                referencedTable: $$BudgetsTableReferences
                                    ._categoryIdTable(db),
                                referencedColumn: $$BudgetsTableReferences
                                    ._categoryIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BudgetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetsTable,
      BudgetRow,
      $$BudgetsTableFilterComposer,
      $$BudgetsTableOrderingComposer,
      $$BudgetsTableAnnotationComposer,
      $$BudgetsTableCreateCompanionBuilder,
      $$BudgetsTableUpdateCompanionBuilder,
      (BudgetRow, $$BudgetsTableReferences),
      BudgetRow,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<bool> biometricsEnabled,
      Value<int> lockAfterSeconds,
      Value<bool> discreetMode,
      Value<bool> onboardingDone,
      Value<int?> referenceIncomeCents,
      Value<int?> investmentGoalCents,
      Value<String?> lastManualAccountId,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<bool> biometricsEnabled,
      Value<int> lockAfterSeconds,
      Value<bool> discreetMode,
      Value<bool> onboardingDone,
      Value<int?> referenceIncomeCents,
      Value<int?> investmentGoalCents,
      Value<String?> lastManualAccountId,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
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

  ColumnFilters<bool> get biometricsEnabled => $composableBuilder(
    column: $table.biometricsEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lockAfterSeconds => $composableBuilder(
    column: $table.lockAfterSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get discreetMode => $composableBuilder(
    column: $table.discreetMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get onboardingDone => $composableBuilder(
    column: $table.onboardingDone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get referenceIncomeCents => $composableBuilder(
    column: $table.referenceIncomeCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get investmentGoalCents => $composableBuilder(
    column: $table.investmentGoalCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastManualAccountId => $composableBuilder(
    column: $table.lastManualAccountId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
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

  ColumnOrderings<bool> get biometricsEnabled => $composableBuilder(
    column: $table.biometricsEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lockAfterSeconds => $composableBuilder(
    column: $table.lockAfterSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get discreetMode => $composableBuilder(
    column: $table.discreetMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onboardingDone => $composableBuilder(
    column: $table.onboardingDone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get referenceIncomeCents => $composableBuilder(
    column: $table.referenceIncomeCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get investmentGoalCents => $composableBuilder(
    column: $table.investmentGoalCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastManualAccountId => $composableBuilder(
    column: $table.lastManualAccountId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get biometricsEnabled => $composableBuilder(
    column: $table.biometricsEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lockAfterSeconds => $composableBuilder(
    column: $table.lockAfterSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get discreetMode => $composableBuilder(
    column: $table.discreetMode,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get onboardingDone => $composableBuilder(
    column: $table.onboardingDone,
    builder: (column) => column,
  );

  GeneratedColumn<int> get referenceIncomeCents => $composableBuilder(
    column: $table.referenceIncomeCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get investmentGoalCents => $composableBuilder(
    column: $table.investmentGoalCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastManualAccountId => $composableBuilder(
    column: $table.lastManualAccountId,
    builder: (column) => column,
  );
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          SettingsRow,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            SettingsRow,
            BaseReferences<_$AppDatabase, $AppSettingsTable, SettingsRow>,
          ),
          SettingsRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<bool> biometricsEnabled = const Value.absent(),
                Value<int> lockAfterSeconds = const Value.absent(),
                Value<bool> discreetMode = const Value.absent(),
                Value<bool> onboardingDone = const Value.absent(),
                Value<int?> referenceIncomeCents = const Value.absent(),
                Value<int?> investmentGoalCents = const Value.absent(),
                Value<String?> lastManualAccountId = const Value.absent(),
              }) => AppSettingsCompanion(
                id: id,
                biometricsEnabled: biometricsEnabled,
                lockAfterSeconds: lockAfterSeconds,
                discreetMode: discreetMode,
                onboardingDone: onboardingDone,
                referenceIncomeCents: referenceIncomeCents,
                investmentGoalCents: investmentGoalCents,
                lastManualAccountId: lastManualAccountId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<bool> biometricsEnabled = const Value.absent(),
                Value<int> lockAfterSeconds = const Value.absent(),
                Value<bool> discreetMode = const Value.absent(),
                Value<bool> onboardingDone = const Value.absent(),
                Value<int?> referenceIncomeCents = const Value.absent(),
                Value<int?> investmentGoalCents = const Value.absent(),
                Value<String?> lastManualAccountId = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                id: id,
                biometricsEnabled: biometricsEnabled,
                lockAfterSeconds: lockAfterSeconds,
                discreetMode: discreetMode,
                onboardingDone: onboardingDone,
                referenceIncomeCents: referenceIncomeCents,
                investmentGoalCents: investmentGoalCents,
                lastManualAccountId: lastManualAccountId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, SettingsRow>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, SettingsRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      SettingsRow,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        SettingsRow,
        BaseReferences<_$AppDatabase, $AppSettingsTable, SettingsRow>,
      ),
      SettingsRow,
      PrefetchHooks Function()
    >;
typedef $$NotificationSuggestionsTableCreateCompanionBuilder =
    NotificationSuggestionsCompanion Function({
      required String id,
      required String noticeKey,
      required String package,
      required String fingerprint,
      required DateTime postedAt,
      required SuggestionStatus status,
      Value<int?> amountCents,
      Value<String?> merchant,
      Value<BankNoticeKind?> kind,
      Value<int> installments,
      Value<String?> chosenAccountId,
      Value<String?> chosenCategoryId,
      Value<String?> rawText,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$NotificationSuggestionsTableUpdateCompanionBuilder =
    NotificationSuggestionsCompanion Function({
      Value<String> id,
      Value<String> noticeKey,
      Value<String> package,
      Value<String> fingerprint,
      Value<DateTime> postedAt,
      Value<SuggestionStatus> status,
      Value<int?> amountCents,
      Value<String?> merchant,
      Value<BankNoticeKind?> kind,
      Value<int> installments,
      Value<String?> chosenAccountId,
      Value<String?> chosenCategoryId,
      Value<String?> rawText,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$NotificationSuggestionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $NotificationSuggestionsTable,
          SuggestionRow
        > {
  $$NotificationSuggestionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AccountsTable _chosenAccountIdTable(_$AppDatabase db) => db.accounts
      .createAlias('notification_suggestions__chosen_account_id__accounts__id');

  $$AccountsTableProcessedTableManager? get chosenAccountId {
    final $_column = $_itemColumn<String>('chosen_account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_chosenAccountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CategoriesTable _chosenCategoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias(
        'notification_suggestions__chosen_category_id__categories__id',
      );

  $$CategoriesTableProcessedTableManager? get chosenCategoryId {
    final $_column = $_itemColumn<String>('chosen_category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_chosenCategoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$NotificationSuggestionsTableFilterComposer
    extends Composer<_$AppDatabase, $NotificationSuggestionsTable> {
  $$NotificationSuggestionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get noticeKey => $composableBuilder(
    column: $table.noticeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get package => $composableBuilder(
    column: $table.package,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get postedAt => $composableBuilder(
    column: $table.postedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SuggestionStatus, SuggestionStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<BankNoticeKind?, BankNoticeKind, String>
  get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get installments => $composableBuilder(
    column: $table.installments,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawText => $composableBuilder(
    column: $table.rawText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get chosenAccountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chosenAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableFilterComposer get chosenCategoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chosenCategoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationSuggestionsTableOrderingComposer
    extends Composer<_$AppDatabase, $NotificationSuggestionsTable> {
  $$NotificationSuggestionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get noticeKey => $composableBuilder(
    column: $table.noticeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get package => $composableBuilder(
    column: $table.package,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get postedAt => $composableBuilder(
    column: $table.postedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get installments => $composableBuilder(
    column: $table.installments,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawText => $composableBuilder(
    column: $table.rawText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get chosenAccountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chosenAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableOrderingComposer get chosenCategoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chosenCategoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationSuggestionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotificationSuggestionsTable> {
  $$NotificationSuggestionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get noticeKey =>
      $composableBuilder(column: $table.noticeKey, builder: (column) => column);

  GeneratedColumn<String> get package =>
      $composableBuilder(column: $table.package, builder: (column) => column);

  GeneratedColumn<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get postedAt =>
      $composableBuilder(column: $table.postedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SuggestionStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get merchant =>
      $composableBuilder(column: $table.merchant, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BankNoticeKind?, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get installments => $composableBuilder(
    column: $table.installments,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawText =>
      $composableBuilder(column: $table.rawText, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$AccountsTableAnnotationComposer get chosenAccountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chosenAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableAnnotationComposer get chosenCategoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chosenCategoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationSuggestionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotificationSuggestionsTable,
          SuggestionRow,
          $$NotificationSuggestionsTableFilterComposer,
          $$NotificationSuggestionsTableOrderingComposer,
          $$NotificationSuggestionsTableAnnotationComposer,
          $$NotificationSuggestionsTableCreateCompanionBuilder,
          $$NotificationSuggestionsTableUpdateCompanionBuilder,
          (SuggestionRow, $$NotificationSuggestionsTableReferences),
          SuggestionRow,
          PrefetchHooks Function({bool chosenAccountId, bool chosenCategoryId})
        > {
  $$NotificationSuggestionsTableTableManager(
    _$AppDatabase db,
    $NotificationSuggestionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationSuggestionsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$NotificationSuggestionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$NotificationSuggestionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> noticeKey = const Value.absent(),
                Value<String> package = const Value.absent(),
                Value<String> fingerprint = const Value.absent(),
                Value<DateTime> postedAt = const Value.absent(),
                Value<SuggestionStatus> status = const Value.absent(),
                Value<int?> amountCents = const Value.absent(),
                Value<String?> merchant = const Value.absent(),
                Value<BankNoticeKind?> kind = const Value.absent(),
                Value<int> installments = const Value.absent(),
                Value<String?> chosenAccountId = const Value.absent(),
                Value<String?> chosenCategoryId = const Value.absent(),
                Value<String?> rawText = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotificationSuggestionsCompanion(
                id: id,
                noticeKey: noticeKey,
                package: package,
                fingerprint: fingerprint,
                postedAt: postedAt,
                status: status,
                amountCents: amountCents,
                merchant: merchant,
                kind: kind,
                installments: installments,
                chosenAccountId: chosenAccountId,
                chosenCategoryId: chosenCategoryId,
                rawText: rawText,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String noticeKey,
                required String package,
                required String fingerprint,
                required DateTime postedAt,
                required SuggestionStatus status,
                Value<int?> amountCents = const Value.absent(),
                Value<String?> merchant = const Value.absent(),
                Value<BankNoticeKind?> kind = const Value.absent(),
                Value<int> installments = const Value.absent(),
                Value<String?> chosenAccountId = const Value.absent(),
                Value<String?> chosenCategoryId = const Value.absent(),
                Value<String?> rawText = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => NotificationSuggestionsCompanion.insert(
                id: id,
                noticeKey: noticeKey,
                package: package,
                fingerprint: fingerprint,
                postedAt: postedAt,
                status: status,
                amountCents: amountCents,
                merchant: merchant,
                kind: kind,
                installments: installments,
                chosenAccountId: chosenAccountId,
                chosenCategoryId: chosenCategoryId,
                rawText: rawText,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NotificationSuggestionsTable, SuggestionRow>(
                    table,
                  ),
                  $$NotificationSuggestionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({chosenAccountId = false, chosenCategoryId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (chosenAccountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.chosenAccountId,
                                    referencedTable:
                                        $$NotificationSuggestionsTableReferences
                                            ._chosenAccountIdTable(db),
                                    referencedColumn:
                                        $$NotificationSuggestionsTableReferences
                                            ._chosenAccountIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (chosenCategoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.chosenCategoryId,
                                    referencedTable:
                                        $$NotificationSuggestionsTableReferences
                                            ._chosenCategoryIdTable(db),
                                    referencedColumn:
                                        $$NotificationSuggestionsTableReferences
                                            ._chosenCategoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$NotificationSuggestionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotificationSuggestionsTable,
      SuggestionRow,
      $$NotificationSuggestionsTableFilterComposer,
      $$NotificationSuggestionsTableOrderingComposer,
      $$NotificationSuggestionsTableAnnotationComposer,
      $$NotificationSuggestionsTableCreateCompanionBuilder,
      $$NotificationSuggestionsTableUpdateCompanionBuilder,
      (SuggestionRow, $$NotificationSuggestionsTableReferences),
      SuggestionRow,
      PrefetchHooks Function({bool chosenAccountId, bool chosenCategoryId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$StatementsTableTableManager get statements =>
      $$StatementsTableTableManager(_db, _db.statements);
  $$ImportBatchesTableTableManager get importBatches =>
      $$ImportBatchesTableTableManager(_db, _db.importBatches);
  $$InstallmentGroupsTableTableManager get installmentGroups =>
      $$InstallmentGroupsTableTableManager(_db, _db.installmentGroups);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$PeopleTableTableManager get people =>
      $$PeopleTableTableManager(_db, _db.people);
  $$TransactionSharesTableTableManager get transactionShares =>
      $$TransactionSharesTableTableManager(_db, _db.transactionShares);
  $$MerchantRulesTableTableManager get merchantRules =>
      $$MerchantRulesTableTableManager(_db, _db.merchantRules);
  $$BudgetsTableTableManager get budgets =>
      $$BudgetsTableTableManager(_db, _db.budgets);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$NotificationSuggestionsTableTableManager get notificationSuggestions =>
      $$NotificationSuggestionsTableTableManager(
        _db,
        _db.notificationSuggestions,
      );
}
