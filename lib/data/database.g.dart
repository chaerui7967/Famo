// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $EventsTable extends Events with TableInfo<$EventsTable, EventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _allDayMeta = const VerificationMeta('allDay');
  @override
  late final GeneratedColumn<bool> allDay = GeneratedColumn<bool>(
    'all_day',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("all_day" IN (0, 1))',
    ),
  );
  static const VerificationMeta _placeMeta = const VerificationMeta('place');
  @override
  late final GeneratedColumn<String> place = GeneratedColumn<String>(
    'place',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _memoMeta = const VerificationMeta('memo');
  @override
  late final GeneratedColumn<String> memo = GeneratedColumn<String>(
    'memo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _startAtMeta = const VerificationMeta(
    'startAt',
  );
  @override
  late final GeneratedColumn<DateTime> startAt = GeneratedColumn<DateTime>(
    'start_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endAtMeta = const VerificationMeta('endAt');
  @override
  late final GeneratedColumn<DateTime> endAt = GeneratedColumn<DateTime>(
    'end_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<String> startDate = GeneratedColumn<String>(
    'start_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  @override
  late final GeneratedColumn<String> endDate = GeneratedColumn<String>(
    'end_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _calendarIdMeta = const VerificationMeta(
    'calendarId',
  );
  @override
  late final GeneratedColumn<String> calendarId = GeneratedColumn<String>(
    'calendar_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceEventIdMeta = const VerificationMeta(
    'deviceEventId',
  );
  @override
  late final GeneratedColumn<String> deviceEventId = GeneratedColumn<String>(
    'device_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurrenceStartMeta = const VerificationMeta(
    'occurrenceStart',
  );
  @override
  late final GeneratedColumn<DateTime> occurrenceStart =
      GeneratedColumn<DateTime>(
        'occurrence_start',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _importedMeta = const VerificationMeta(
    'imported',
  );
  @override
  late final GeneratedColumn<bool> imported = GeneratedColumn<bool>(
    'imported',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("imported" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _seriesIdMeta = const VerificationMeta(
    'seriesId',
  );
  @override
  late final GeneratedColumn<String> seriesId = GeneratedColumn<String>(
    'series_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _onServerMeta = const VerificationMeta(
    'onServer',
  );
  @override
  late final GeneratedColumn<bool> onServer = GeneratedColumn<bool>(
    'on_server',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("on_server" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _contentDirtyMeta = const VerificationMeta(
    'contentDirty',
  );
  @override
  late final GeneratedColumn<bool> contentDirty = GeneratedColumn<bool>(
    'content_dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("content_dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sharesDirtyMeta = const VerificationMeta(
    'sharesDirty',
  );
  @override
  late final GeneratedColumn<bool> sharesDirty = GeneratedColumn<bool>(
    'shares_dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("shares_dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reminderMeta = const VerificationMeta(
    'reminder',
  );
  @override
  late final GeneratedColumn<int> reminder = GeneratedColumn<int>(
    'reminder',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    title,
    allDay,
    place,
    memo,
    startAt,
    endAt,
    startDate,
    endDate,
    calendarId,
    deviceEventId,
    occurrenceStart,
    updatedAt,
    deletedAt,
    imported,
    seriesId,
    onServer,
    contentDirty,
    sharesDirty,
    revision,
    reminder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'events';
  @override
  VerificationContext validateIntegrity(
    Insertable<EventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('all_day')) {
      context.handle(
        _allDayMeta,
        allDay.isAcceptableOrUnknown(data['all_day']!, _allDayMeta),
      );
    } else if (isInserting) {
      context.missing(_allDayMeta);
    }
    if (data.containsKey('place')) {
      context.handle(
        _placeMeta,
        place.isAcceptableOrUnknown(data['place']!, _placeMeta),
      );
    }
    if (data.containsKey('memo')) {
      context.handle(
        _memoMeta,
        memo.isAcceptableOrUnknown(data['memo']!, _memoMeta),
      );
    }
    if (data.containsKey('start_at')) {
      context.handle(
        _startAtMeta,
        startAt.isAcceptableOrUnknown(data['start_at']!, _startAtMeta),
      );
    }
    if (data.containsKey('end_at')) {
      context.handle(
        _endAtMeta,
        endAt.isAcceptableOrUnknown(data['end_at']!, _endAtMeta),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    }
    if (data.containsKey('calendar_id')) {
      context.handle(
        _calendarIdMeta,
        calendarId.isAcceptableOrUnknown(data['calendar_id']!, _calendarIdMeta),
      );
    }
    if (data.containsKey('device_event_id')) {
      context.handle(
        _deviceEventIdMeta,
        deviceEventId.isAcceptableOrUnknown(
          data['device_event_id']!,
          _deviceEventIdMeta,
        ),
      );
    }
    if (data.containsKey('occurrence_start')) {
      context.handle(
        _occurrenceStartMeta,
        occurrenceStart.isAcceptableOrUnknown(
          data['occurrence_start']!,
          _occurrenceStartMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('imported')) {
      context.handle(
        _importedMeta,
        imported.isAcceptableOrUnknown(data['imported']!, _importedMeta),
      );
    }
    if (data.containsKey('series_id')) {
      context.handle(
        _seriesIdMeta,
        seriesId.isAcceptableOrUnknown(data['series_id']!, _seriesIdMeta),
      );
    }
    if (data.containsKey('on_server')) {
      context.handle(
        _onServerMeta,
        onServer.isAcceptableOrUnknown(data['on_server']!, _onServerMeta),
      );
    }
    if (data.containsKey('content_dirty')) {
      context.handle(
        _contentDirtyMeta,
        contentDirty.isAcceptableOrUnknown(
          data['content_dirty']!,
          _contentDirtyMeta,
        ),
      );
    }
    if (data.containsKey('shares_dirty')) {
      context.handle(
        _sharesDirtyMeta,
        sharesDirty.isAcceptableOrUnknown(
          data['shares_dirty']!,
          _sharesDirtyMeta,
        ),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('reminder')) {
      context.handle(
        _reminderMeta,
        reminder.isAcceptableOrUnknown(data['reminder']!, _reminderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      allDay: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}all_day'],
      )!,
      place: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place'],
      )!,
      memo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}memo'],
      )!,
      startAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_at'],
      ),
      endAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_at'],
      ),
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_date'],
      ),
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_date'],
      ),
      calendarId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}calendar_id'],
      ),
      deviceEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_event_id'],
      ),
      occurrenceStart: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurrence_start'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      imported: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}imported'],
      )!,
      seriesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series_id'],
      ),
      onServer: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}on_server'],
      )!,
      contentDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}content_dirty'],
      )!,
      sharesDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}shares_dirty'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      reminder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder'],
      ),
    );
  }

  @override
  $EventsTable createAlias(String alias) {
    return $EventsTable(attachedDatabase, alias);
  }
}

class EventRow extends DataClass implements Insertable<EventRow> {
  final String id;
  final String ownerId;
  final String title;
  final bool allDay;
  final String place;
  final String memo;

  /// 시각이 있는 일정. 시간대와 무관한 유닉스 시각으로 저장된다.
  final DateTime? startAt;
  final DateTime? endAt;

  /// 종일 일정. 시간대가 바뀌어도 날짜가 밀리지 않게 yyyy-MM-dd 글자로 둔다.
  final String? startDate;
  final String? endDate;

  /// 휴대폰 달력에서 가져온 일정에만 있다. 이 세 값으로 중복을 막는다.
  final String? calendarId;
  final String? deviceEventId;

  /// 반복 일정의 회차 시작. 반복이 아니면 비운다.
  final DateTime? occurrenceStart;
  final DateTime updatedAt;

  /// 바로 지우면 다른 휴대폰이 삭제를 알 수 없어 표시만 한다.
  final DateTime? deletedAt;

  /// 가져온 일정인지. 이 휴대폰에서 가져온 것은 [deviceEventId]도 있다.
  final bool imported;

  /// 서버에서 받은 반복 일정의 묶음.
  final String? seriesId;

  /// 서버에 올라가 있는지. 공유한 적이 없으면 false다.
  final bool onServer;

  /// 아직 서버에 보내지 않은 변경.
  final bool contentDirty;
  final bool sharesDirty;

  /// 휴대폰에서 바꿀 때마다 1씩 는다. 보내는 사이에 또 바뀐 것을 알아본다.
  final int revision;

  /// 시작 몇 분 전에 알릴지. 이 휴대폰에서만 쓴다.
  final int? reminder;
  const EventRow({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.allDay,
    required this.place,
    required this.memo,
    this.startAt,
    this.endAt,
    this.startDate,
    this.endDate,
    this.calendarId,
    this.deviceEventId,
    this.occurrenceStart,
    required this.updatedAt,
    this.deletedAt,
    required this.imported,
    this.seriesId,
    required this.onServer,
    required this.contentDirty,
    required this.sharesDirty,
    required this.revision,
    this.reminder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['title'] = Variable<String>(title);
    map['all_day'] = Variable<bool>(allDay);
    map['place'] = Variable<String>(place);
    map['memo'] = Variable<String>(memo);
    if (!nullToAbsent || startAt != null) {
      map['start_at'] = Variable<DateTime>(startAt);
    }
    if (!nullToAbsent || endAt != null) {
      map['end_at'] = Variable<DateTime>(endAt);
    }
    if (!nullToAbsent || startDate != null) {
      map['start_date'] = Variable<String>(startDate);
    }
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<String>(endDate);
    }
    if (!nullToAbsent || calendarId != null) {
      map['calendar_id'] = Variable<String>(calendarId);
    }
    if (!nullToAbsent || deviceEventId != null) {
      map['device_event_id'] = Variable<String>(deviceEventId);
    }
    if (!nullToAbsent || occurrenceStart != null) {
      map['occurrence_start'] = Variable<DateTime>(occurrenceStart);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['imported'] = Variable<bool>(imported);
    if (!nullToAbsent || seriesId != null) {
      map['series_id'] = Variable<String>(seriesId);
    }
    map['on_server'] = Variable<bool>(onServer);
    map['content_dirty'] = Variable<bool>(contentDirty);
    map['shares_dirty'] = Variable<bool>(sharesDirty);
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || reminder != null) {
      map['reminder'] = Variable<int>(reminder);
    }
    return map;
  }

  EventsCompanion toCompanion(bool nullToAbsent) {
    return EventsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      title: Value(title),
      allDay: Value(allDay),
      place: Value(place),
      memo: Value(memo),
      startAt: startAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startAt),
      endAt: endAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endAt),
      startDate: startDate == null && nullToAbsent
          ? const Value.absent()
          : Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      calendarId: calendarId == null && nullToAbsent
          ? const Value.absent()
          : Value(calendarId),
      deviceEventId: deviceEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(deviceEventId),
      occurrenceStart: occurrenceStart == null && nullToAbsent
          ? const Value.absent()
          : Value(occurrenceStart),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      imported: Value(imported),
      seriesId: seriesId == null && nullToAbsent
          ? const Value.absent()
          : Value(seriesId),
      onServer: Value(onServer),
      contentDirty: Value(contentDirty),
      sharesDirty: Value(sharesDirty),
      revision: Value(revision),
      reminder: reminder == null && nullToAbsent
          ? const Value.absent()
          : Value(reminder),
    );
  }

  factory EventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EventRow(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      title: serializer.fromJson<String>(json['title']),
      allDay: serializer.fromJson<bool>(json['allDay']),
      place: serializer.fromJson<String>(json['place']),
      memo: serializer.fromJson<String>(json['memo']),
      startAt: serializer.fromJson<DateTime?>(json['startAt']),
      endAt: serializer.fromJson<DateTime?>(json['endAt']),
      startDate: serializer.fromJson<String?>(json['startDate']),
      endDate: serializer.fromJson<String?>(json['endDate']),
      calendarId: serializer.fromJson<String?>(json['calendarId']),
      deviceEventId: serializer.fromJson<String?>(json['deviceEventId']),
      occurrenceStart: serializer.fromJson<DateTime?>(json['occurrenceStart']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      imported: serializer.fromJson<bool>(json['imported']),
      seriesId: serializer.fromJson<String?>(json['seriesId']),
      onServer: serializer.fromJson<bool>(json['onServer']),
      contentDirty: serializer.fromJson<bool>(json['contentDirty']),
      sharesDirty: serializer.fromJson<bool>(json['sharesDirty']),
      revision: serializer.fromJson<int>(json['revision']),
      reminder: serializer.fromJson<int?>(json['reminder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ownerId': serializer.toJson<String>(ownerId),
      'title': serializer.toJson<String>(title),
      'allDay': serializer.toJson<bool>(allDay),
      'place': serializer.toJson<String>(place),
      'memo': serializer.toJson<String>(memo),
      'startAt': serializer.toJson<DateTime?>(startAt),
      'endAt': serializer.toJson<DateTime?>(endAt),
      'startDate': serializer.toJson<String?>(startDate),
      'endDate': serializer.toJson<String?>(endDate),
      'calendarId': serializer.toJson<String?>(calendarId),
      'deviceEventId': serializer.toJson<String?>(deviceEventId),
      'occurrenceStart': serializer.toJson<DateTime?>(occurrenceStart),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'imported': serializer.toJson<bool>(imported),
      'seriesId': serializer.toJson<String?>(seriesId),
      'onServer': serializer.toJson<bool>(onServer),
      'contentDirty': serializer.toJson<bool>(contentDirty),
      'sharesDirty': serializer.toJson<bool>(sharesDirty),
      'revision': serializer.toJson<int>(revision),
      'reminder': serializer.toJson<int?>(reminder),
    };
  }

  EventRow copyWith({
    String? id,
    String? ownerId,
    String? title,
    bool? allDay,
    String? place,
    String? memo,
    Value<DateTime?> startAt = const Value.absent(),
    Value<DateTime?> endAt = const Value.absent(),
    Value<String?> startDate = const Value.absent(),
    Value<String?> endDate = const Value.absent(),
    Value<String?> calendarId = const Value.absent(),
    Value<String?> deviceEventId = const Value.absent(),
    Value<DateTime?> occurrenceStart = const Value.absent(),
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? imported,
    Value<String?> seriesId = const Value.absent(),
    bool? onServer,
    bool? contentDirty,
    bool? sharesDirty,
    int? revision,
    Value<int?> reminder = const Value.absent(),
  }) => EventRow(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    title: title ?? this.title,
    allDay: allDay ?? this.allDay,
    place: place ?? this.place,
    memo: memo ?? this.memo,
    startAt: startAt.present ? startAt.value : this.startAt,
    endAt: endAt.present ? endAt.value : this.endAt,
    startDate: startDate.present ? startDate.value : this.startDate,
    endDate: endDate.present ? endDate.value : this.endDate,
    calendarId: calendarId.present ? calendarId.value : this.calendarId,
    deviceEventId: deviceEventId.present
        ? deviceEventId.value
        : this.deviceEventId,
    occurrenceStart: occurrenceStart.present
        ? occurrenceStart.value
        : this.occurrenceStart,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    imported: imported ?? this.imported,
    seriesId: seriesId.present ? seriesId.value : this.seriesId,
    onServer: onServer ?? this.onServer,
    contentDirty: contentDirty ?? this.contentDirty,
    sharesDirty: sharesDirty ?? this.sharesDirty,
    revision: revision ?? this.revision,
    reminder: reminder.present ? reminder.value : this.reminder,
  );
  EventRow copyWithCompanion(EventsCompanion data) {
    return EventRow(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      title: data.title.present ? data.title.value : this.title,
      allDay: data.allDay.present ? data.allDay.value : this.allDay,
      place: data.place.present ? data.place.value : this.place,
      memo: data.memo.present ? data.memo.value : this.memo,
      startAt: data.startAt.present ? data.startAt.value : this.startAt,
      endAt: data.endAt.present ? data.endAt.value : this.endAt,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      calendarId: data.calendarId.present
          ? data.calendarId.value
          : this.calendarId,
      deviceEventId: data.deviceEventId.present
          ? data.deviceEventId.value
          : this.deviceEventId,
      occurrenceStart: data.occurrenceStart.present
          ? data.occurrenceStart.value
          : this.occurrenceStart,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      imported: data.imported.present ? data.imported.value : this.imported,
      seriesId: data.seriesId.present ? data.seriesId.value : this.seriesId,
      onServer: data.onServer.present ? data.onServer.value : this.onServer,
      contentDirty: data.contentDirty.present
          ? data.contentDirty.value
          : this.contentDirty,
      sharesDirty: data.sharesDirty.present
          ? data.sharesDirty.value
          : this.sharesDirty,
      revision: data.revision.present ? data.revision.value : this.revision,
      reminder: data.reminder.present ? data.reminder.value : this.reminder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EventRow(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('allDay: $allDay, ')
          ..write('place: $place, ')
          ..write('memo: $memo, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('calendarId: $calendarId, ')
          ..write('deviceEventId: $deviceEventId, ')
          ..write('occurrenceStart: $occurrenceStart, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('imported: $imported, ')
          ..write('seriesId: $seriesId, ')
          ..write('onServer: $onServer, ')
          ..write('contentDirty: $contentDirty, ')
          ..write('sharesDirty: $sharesDirty, ')
          ..write('revision: $revision, ')
          ..write('reminder: $reminder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    ownerId,
    title,
    allDay,
    place,
    memo,
    startAt,
    endAt,
    startDate,
    endDate,
    calendarId,
    deviceEventId,
    occurrenceStart,
    updatedAt,
    deletedAt,
    imported,
    seriesId,
    onServer,
    contentDirty,
    sharesDirty,
    revision,
    reminder,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EventRow &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.title == this.title &&
          other.allDay == this.allDay &&
          other.place == this.place &&
          other.memo == this.memo &&
          other.startAt == this.startAt &&
          other.endAt == this.endAt &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.calendarId == this.calendarId &&
          other.deviceEventId == this.deviceEventId &&
          other.occurrenceStart == this.occurrenceStart &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.imported == this.imported &&
          other.seriesId == this.seriesId &&
          other.onServer == this.onServer &&
          other.contentDirty == this.contentDirty &&
          other.sharesDirty == this.sharesDirty &&
          other.revision == this.revision &&
          other.reminder == this.reminder);
}

class EventsCompanion extends UpdateCompanion<EventRow> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> title;
  final Value<bool> allDay;
  final Value<String> place;
  final Value<String> memo;
  final Value<DateTime?> startAt;
  final Value<DateTime?> endAt;
  final Value<String?> startDate;
  final Value<String?> endDate;
  final Value<String?> calendarId;
  final Value<String?> deviceEventId;
  final Value<DateTime?> occurrenceStart;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> imported;
  final Value<String?> seriesId;
  final Value<bool> onServer;
  final Value<bool> contentDirty;
  final Value<bool> sharesDirty;
  final Value<int> revision;
  final Value<int?> reminder;
  final Value<int> rowid;
  const EventsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.title = const Value.absent(),
    this.allDay = const Value.absent(),
    this.place = const Value.absent(),
    this.memo = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.calendarId = const Value.absent(),
    this.deviceEventId = const Value.absent(),
    this.occurrenceStart = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.imported = const Value.absent(),
    this.seriesId = const Value.absent(),
    this.onServer = const Value.absent(),
    this.contentDirty = const Value.absent(),
    this.sharesDirty = const Value.absent(),
    this.revision = const Value.absent(),
    this.reminder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EventsCompanion.insert({
    required String id,
    required String ownerId,
    required String title,
    required bool allDay,
    this.place = const Value.absent(),
    this.memo = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.calendarId = const Value.absent(),
    this.deviceEventId = const Value.absent(),
    this.occurrenceStart = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.imported = const Value.absent(),
    this.seriesId = const Value.absent(),
    this.onServer = const Value.absent(),
    this.contentDirty = const Value.absent(),
    this.sharesDirty = const Value.absent(),
    this.revision = const Value.absent(),
    this.reminder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       title = Value(title),
       allDay = Value(allDay),
       updatedAt = Value(updatedAt);
  static Insertable<EventRow> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? title,
    Expression<bool>? allDay,
    Expression<String>? place,
    Expression<String>? memo,
    Expression<DateTime>? startAt,
    Expression<DateTime>? endAt,
    Expression<String>? startDate,
    Expression<String>? endDate,
    Expression<String>? calendarId,
    Expression<String>? deviceEventId,
    Expression<DateTime>? occurrenceStart,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? imported,
    Expression<String>? seriesId,
    Expression<bool>? onServer,
    Expression<bool>? contentDirty,
    Expression<bool>? sharesDirty,
    Expression<int>? revision,
    Expression<int>? reminder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (title != null) 'title': title,
      if (allDay != null) 'all_day': allDay,
      if (place != null) 'place': place,
      if (memo != null) 'memo': memo,
      if (startAt != null) 'start_at': startAt,
      if (endAt != null) 'end_at': endAt,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (calendarId != null) 'calendar_id': calendarId,
      if (deviceEventId != null) 'device_event_id': deviceEventId,
      if (occurrenceStart != null) 'occurrence_start': occurrenceStart,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (imported != null) 'imported': imported,
      if (seriesId != null) 'series_id': seriesId,
      if (onServer != null) 'on_server': onServer,
      if (contentDirty != null) 'content_dirty': contentDirty,
      if (sharesDirty != null) 'shares_dirty': sharesDirty,
      if (revision != null) 'revision': revision,
      if (reminder != null) 'reminder': reminder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EventsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? title,
    Value<bool>? allDay,
    Value<String>? place,
    Value<String>? memo,
    Value<DateTime?>? startAt,
    Value<DateTime?>? endAt,
    Value<String?>? startDate,
    Value<String?>? endDate,
    Value<String?>? calendarId,
    Value<String?>? deviceEventId,
    Value<DateTime?>? occurrenceStart,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? imported,
    Value<String?>? seriesId,
    Value<bool>? onServer,
    Value<bool>? contentDirty,
    Value<bool>? sharesDirty,
    Value<int>? revision,
    Value<int?>? reminder,
    Value<int>? rowid,
  }) {
    return EventsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      allDay: allDay ?? this.allDay,
      place: place ?? this.place,
      memo: memo ?? this.memo,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      calendarId: calendarId ?? this.calendarId,
      deviceEventId: deviceEventId ?? this.deviceEventId,
      occurrenceStart: occurrenceStart ?? this.occurrenceStart,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      imported: imported ?? this.imported,
      seriesId: seriesId ?? this.seriesId,
      onServer: onServer ?? this.onServer,
      contentDirty: contentDirty ?? this.contentDirty,
      sharesDirty: sharesDirty ?? this.sharesDirty,
      revision: revision ?? this.revision,
      reminder: reminder ?? this.reminder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (allDay.present) {
      map['all_day'] = Variable<bool>(allDay.value);
    }
    if (place.present) {
      map['place'] = Variable<String>(place.value);
    }
    if (memo.present) {
      map['memo'] = Variable<String>(memo.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<DateTime>(startAt.value);
    }
    if (endAt.present) {
      map['end_at'] = Variable<DateTime>(endAt.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(endDate.value);
    }
    if (calendarId.present) {
      map['calendar_id'] = Variable<String>(calendarId.value);
    }
    if (deviceEventId.present) {
      map['device_event_id'] = Variable<String>(deviceEventId.value);
    }
    if (occurrenceStart.present) {
      map['occurrence_start'] = Variable<DateTime>(occurrenceStart.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (imported.present) {
      map['imported'] = Variable<bool>(imported.value);
    }
    if (seriesId.present) {
      map['series_id'] = Variable<String>(seriesId.value);
    }
    if (onServer.present) {
      map['on_server'] = Variable<bool>(onServer.value);
    }
    if (contentDirty.present) {
      map['content_dirty'] = Variable<bool>(contentDirty.value);
    }
    if (sharesDirty.present) {
      map['shares_dirty'] = Variable<bool>(sharesDirty.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (reminder.present) {
      map['reminder'] = Variable<int>(reminder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('allDay: $allDay, ')
          ..write('place: $place, ')
          ..write('memo: $memo, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('calendarId: $calendarId, ')
          ..write('deviceEventId: $deviceEventId, ')
          ..write('occurrenceStart: $occurrenceStart, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('imported: $imported, ')
          ..write('seriesId: $seriesId, ')
          ..write('onServer: $onServer, ')
          ..write('contentDirty: $contentDirty, ')
          ..write('sharesDirty: $sharesDirty, ')
          ..write('revision: $revision, ')
          ..write('reminder: $reminder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EventSharesTable extends EventShares
    with TableInfo<$EventSharesTable, EventShare> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventSharesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confirmRequestedMeta = const VerificationMeta(
    'confirmRequested',
  );
  @override
  late final GeneratedColumn<bool> confirmRequested = GeneratedColumn<bool>(
    'confirm_requested',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("confirm_requested" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _confirmedMeta = const VerificationMeta(
    'confirmed',
  );
  @override
  late final GeneratedColumn<bool> confirmed = GeneratedColumn<bool>(
    'confirmed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("confirmed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _declinedMeta = const VerificationMeta(
    'declined',
  );
  @override
  late final GeneratedColumn<bool> declined = GeneratedColumn<bool>(
    'declined',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("declined" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _confirmDirtyMeta = const VerificationMeta(
    'confirmDirty',
  );
  @override
  late final GeneratedColumn<bool> confirmDirty = GeneratedColumn<bool>(
    'confirm_dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("confirm_dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    eventId,
    memberId,
    confirmRequested,
    confirmed,
    declined,
    confirmDirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'event_shares';
  @override
  VerificationContext validateIntegrity(
    Insertable<EventShare> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    } else if (isInserting) {
      context.missing(_memberIdMeta);
    }
    if (data.containsKey('confirm_requested')) {
      context.handle(
        _confirmRequestedMeta,
        confirmRequested.isAcceptableOrUnknown(
          data['confirm_requested']!,
          _confirmRequestedMeta,
        ),
      );
    }
    if (data.containsKey('confirmed')) {
      context.handle(
        _confirmedMeta,
        confirmed.isAcceptableOrUnknown(data['confirmed']!, _confirmedMeta),
      );
    }
    if (data.containsKey('declined')) {
      context.handle(
        _declinedMeta,
        declined.isAcceptableOrUnknown(data['declined']!, _declinedMeta),
      );
    }
    if (data.containsKey('confirm_dirty')) {
      context.handle(
        _confirmDirtyMeta,
        confirmDirty.isAcceptableOrUnknown(
          data['confirm_dirty']!,
          _confirmDirtyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {eventId, memberId};
  @override
  EventShare map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EventShare(
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      )!,
      confirmRequested: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}confirm_requested'],
      )!,
      confirmed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}confirmed'],
      )!,
      declined: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}declined'],
      )!,
      confirmDirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}confirm_dirty'],
      )!,
    );
  }

  @override
  $EventSharesTable createAlias(String alias) {
    return $EventSharesTable(attachedDatabase, alias);
  }
}

class EventShare extends DataClass implements Insertable<EventShare> {
  final String eventId;
  final String memberId;
  final bool confirmRequested;
  final bool confirmed;
  final bool declined;

  /// 요청이나 답을 아직 서버에 보내지 않았는지.
  final bool confirmDirty;
  const EventShare({
    required this.eventId,
    required this.memberId,
    required this.confirmRequested,
    required this.confirmed,
    required this.declined,
    required this.confirmDirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['event_id'] = Variable<String>(eventId);
    map['member_id'] = Variable<String>(memberId);
    map['confirm_requested'] = Variable<bool>(confirmRequested);
    map['confirmed'] = Variable<bool>(confirmed);
    map['declined'] = Variable<bool>(declined);
    map['confirm_dirty'] = Variable<bool>(confirmDirty);
    return map;
  }

  EventSharesCompanion toCompanion(bool nullToAbsent) {
    return EventSharesCompanion(
      eventId: Value(eventId),
      memberId: Value(memberId),
      confirmRequested: Value(confirmRequested),
      confirmed: Value(confirmed),
      declined: Value(declined),
      confirmDirty: Value(confirmDirty),
    );
  }

  factory EventShare.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EventShare(
      eventId: serializer.fromJson<String>(json['eventId']),
      memberId: serializer.fromJson<String>(json['memberId']),
      confirmRequested: serializer.fromJson<bool>(json['confirmRequested']),
      confirmed: serializer.fromJson<bool>(json['confirmed']),
      declined: serializer.fromJson<bool>(json['declined']),
      confirmDirty: serializer.fromJson<bool>(json['confirmDirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'eventId': serializer.toJson<String>(eventId),
      'memberId': serializer.toJson<String>(memberId),
      'confirmRequested': serializer.toJson<bool>(confirmRequested),
      'confirmed': serializer.toJson<bool>(confirmed),
      'declined': serializer.toJson<bool>(declined),
      'confirmDirty': serializer.toJson<bool>(confirmDirty),
    };
  }

  EventShare copyWith({
    String? eventId,
    String? memberId,
    bool? confirmRequested,
    bool? confirmed,
    bool? declined,
    bool? confirmDirty,
  }) => EventShare(
    eventId: eventId ?? this.eventId,
    memberId: memberId ?? this.memberId,
    confirmRequested: confirmRequested ?? this.confirmRequested,
    confirmed: confirmed ?? this.confirmed,
    declined: declined ?? this.declined,
    confirmDirty: confirmDirty ?? this.confirmDirty,
  );
  EventShare copyWithCompanion(EventSharesCompanion data) {
    return EventShare(
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      confirmRequested: data.confirmRequested.present
          ? data.confirmRequested.value
          : this.confirmRequested,
      confirmed: data.confirmed.present ? data.confirmed.value : this.confirmed,
      declined: data.declined.present ? data.declined.value : this.declined,
      confirmDirty: data.confirmDirty.present
          ? data.confirmDirty.value
          : this.confirmDirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EventShare(')
          ..write('eventId: $eventId, ')
          ..write('memberId: $memberId, ')
          ..write('confirmRequested: $confirmRequested, ')
          ..write('confirmed: $confirmed, ')
          ..write('declined: $declined, ')
          ..write('confirmDirty: $confirmDirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    eventId,
    memberId,
    confirmRequested,
    confirmed,
    declined,
    confirmDirty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EventShare &&
          other.eventId == this.eventId &&
          other.memberId == this.memberId &&
          other.confirmRequested == this.confirmRequested &&
          other.confirmed == this.confirmed &&
          other.declined == this.declined &&
          other.confirmDirty == this.confirmDirty);
}

class EventSharesCompanion extends UpdateCompanion<EventShare> {
  final Value<String> eventId;
  final Value<String> memberId;
  final Value<bool> confirmRequested;
  final Value<bool> confirmed;
  final Value<bool> declined;
  final Value<bool> confirmDirty;
  final Value<int> rowid;
  const EventSharesCompanion({
    this.eventId = const Value.absent(),
    this.memberId = const Value.absent(),
    this.confirmRequested = const Value.absent(),
    this.confirmed = const Value.absent(),
    this.declined = const Value.absent(),
    this.confirmDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EventSharesCompanion.insert({
    required String eventId,
    required String memberId,
    this.confirmRequested = const Value.absent(),
    this.confirmed = const Value.absent(),
    this.declined = const Value.absent(),
    this.confirmDirty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : eventId = Value(eventId),
       memberId = Value(memberId);
  static Insertable<EventShare> custom({
    Expression<String>? eventId,
    Expression<String>? memberId,
    Expression<bool>? confirmRequested,
    Expression<bool>? confirmed,
    Expression<bool>? declined,
    Expression<bool>? confirmDirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (eventId != null) 'event_id': eventId,
      if (memberId != null) 'member_id': memberId,
      if (confirmRequested != null) 'confirm_requested': confirmRequested,
      if (confirmed != null) 'confirmed': confirmed,
      if (declined != null) 'declined': declined,
      if (confirmDirty != null) 'confirm_dirty': confirmDirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EventSharesCompanion copyWith({
    Value<String>? eventId,
    Value<String>? memberId,
    Value<bool>? confirmRequested,
    Value<bool>? confirmed,
    Value<bool>? declined,
    Value<bool>? confirmDirty,
    Value<int>? rowid,
  }) {
    return EventSharesCompanion(
      eventId: eventId ?? this.eventId,
      memberId: memberId ?? this.memberId,
      confirmRequested: confirmRequested ?? this.confirmRequested,
      confirmed: confirmed ?? this.confirmed,
      declined: declined ?? this.declined,
      confirmDirty: confirmDirty ?? this.confirmDirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (confirmRequested.present) {
      map['confirm_requested'] = Variable<bool>(confirmRequested.value);
    }
    if (confirmed.present) {
      map['confirmed'] = Variable<bool>(confirmed.value);
    }
    if (declined.present) {
      map['declined'] = Variable<bool>(declined.value);
    }
    if (confirmDirty.present) {
      map['confirm_dirty'] = Variable<bool>(confirmDirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventSharesCompanion(')
          ..write('eventId: $eventId, ')
          ..write('memberId: $memberId, ')
          ..write('confirmRequested: $confirmRequested, ')
          ..write('confirmed: $confirmed, ')
          ..write('declined: $declined, ')
          ..write('confirmDirty: $confirmDirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CalendarsTable extends Calendars
    with TableInfo<$CalendarsTable, Calendar> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CalendarsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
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
  static const VerificationMeta _deviceCalendarIdMeta = const VerificationMeta(
    'deviceCalendarId',
  );
  @override
  late final GeneratedColumn<String> deviceCalendarId = GeneratedColumn<String>(
    'device_calendar_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, ownerId, name, deviceCalendarId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'calendars';
  @override
  VerificationContext validateIntegrity(
    Insertable<Calendar> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('device_calendar_id')) {
      context.handle(
        _deviceCalendarIdMeta,
        deviceCalendarId.isAcceptableOrUnknown(
          data['device_calendar_id']!,
          _deviceCalendarIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_deviceCalendarIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Calendar map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Calendar(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      deviceCalendarId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_calendar_id'],
      )!,
    );
  }

  @override
  $CalendarsTable createAlias(String alias) {
    return $CalendarsTable(attachedDatabase, alias);
  }
}

class Calendar extends DataClass implements Insertable<Calendar> {
  final String id;
  final String ownerId;
  final String name;
  final String deviceCalendarId;
  const Calendar({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.deviceCalendarId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['name'] = Variable<String>(name);
    map['device_calendar_id'] = Variable<String>(deviceCalendarId);
    return map;
  }

  CalendarsCompanion toCompanion(bool nullToAbsent) {
    return CalendarsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      name: Value(name),
      deviceCalendarId: Value(deviceCalendarId),
    );
  }

  factory Calendar.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Calendar(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      name: serializer.fromJson<String>(json['name']),
      deviceCalendarId: serializer.fromJson<String>(json['deviceCalendarId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ownerId': serializer.toJson<String>(ownerId),
      'name': serializer.toJson<String>(name),
      'deviceCalendarId': serializer.toJson<String>(deviceCalendarId),
    };
  }

  Calendar copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? deviceCalendarId,
  }) => Calendar(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    name: name ?? this.name,
    deviceCalendarId: deviceCalendarId ?? this.deviceCalendarId,
  );
  Calendar copyWithCompanion(CalendarsCompanion data) {
    return Calendar(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      name: data.name.present ? data.name.value : this.name,
      deviceCalendarId: data.deviceCalendarId.present
          ? data.deviceCalendarId.value
          : this.deviceCalendarId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Calendar(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('name: $name, ')
          ..write('deviceCalendarId: $deviceCalendarId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, ownerId, name, deviceCalendarId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Calendar &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.name == this.name &&
          other.deviceCalendarId == this.deviceCalendarId);
}

class CalendarsCompanion extends UpdateCompanion<Calendar> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> name;
  final Value<String> deviceCalendarId;
  final Value<int> rowid;
  const CalendarsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.name = const Value.absent(),
    this.deviceCalendarId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CalendarsCompanion.insert({
    required String id,
    required String ownerId,
    required String name,
    required String deviceCalendarId,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       name = Value(name),
       deviceCalendarId = Value(deviceCalendarId);
  static Insertable<Calendar> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? name,
    Expression<String>? deviceCalendarId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (name != null) 'name': name,
      if (deviceCalendarId != null) 'device_calendar_id': deviceCalendarId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CalendarsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? name,
    Value<String>? deviceCalendarId,
    Value<int>? rowid,
  }) {
    return CalendarsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      deviceCalendarId: deviceCalendarId ?? this.deviceCalendarId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (deviceCalendarId.present) {
      map['device_calendar_id'] = Variable<String>(deviceCalendarId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CalendarsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('name: $name, ')
          ..write('deviceCalendarId: $deviceCalendarId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FamiliesTable extends Families
    with TableInfo<$FamiliesTable, FamilyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FamiliesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _myMemberIdMeta = const VerificationMeta(
    'myMemberId',
  );
  @override
  late final GeneratedColumn<String> myMemberId = GeneratedColumn<String>(
    'my_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, myMemberId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'families';
  @override
  VerificationContext validateIntegrity(
    Insertable<FamilyRow> instance, {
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
    if (data.containsKey('my_member_id')) {
      context.handle(
        _myMemberIdMeta,
        myMemberId.isAcceptableOrUnknown(
          data['my_member_id']!,
          _myMemberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_myMemberIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FamilyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FamilyRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      myMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}my_member_id'],
      )!,
    );
  }

  @override
  $FamiliesTable createAlias(String alias) {
    return $FamiliesTable(attachedDatabase, alias);
  }
}

class FamilyRow extends DataClass implements Insertable<FamilyRow> {
  final String id;
  final String name;
  final String myMemberId;
  const FamilyRow({
    required this.id,
    required this.name,
    required this.myMemberId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['my_member_id'] = Variable<String>(myMemberId);
    return map;
  }

  FamiliesCompanion toCompanion(bool nullToAbsent) {
    return FamiliesCompanion(
      id: Value(id),
      name: Value(name),
      myMemberId: Value(myMemberId),
    );
  }

  factory FamilyRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FamilyRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      myMemberId: serializer.fromJson<String>(json['myMemberId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'myMemberId': serializer.toJson<String>(myMemberId),
    };
  }

  FamilyRow copyWith({String? id, String? name, String? myMemberId}) =>
      FamilyRow(
        id: id ?? this.id,
        name: name ?? this.name,
        myMemberId: myMemberId ?? this.myMemberId,
      );
  FamilyRow copyWithCompanion(FamiliesCompanion data) {
    return FamilyRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      myMemberId: data.myMemberId.present
          ? data.myMemberId.value
          : this.myMemberId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FamilyRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('myMemberId: $myMemberId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, myMemberId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FamilyRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.myMemberId == this.myMemberId);
}

class FamiliesCompanion extends UpdateCompanion<FamilyRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> myMemberId;
  final Value<int> rowid;
  const FamiliesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.myMemberId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FamiliesCompanion.insert({
    required String id,
    required String name,
    required String myMemberId,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       myMemberId = Value(myMemberId);
  static Insertable<FamilyRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? myMemberId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (myMemberId != null) 'my_member_id': myMemberId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FamiliesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? myMemberId,
    Value<int>? rowid,
  }) {
    return FamiliesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      myMemberId: myMemberId ?? this.myMemberId,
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
    if (myMemberId.present) {
      map['my_member_id'] = Variable<String>(myMemberId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FamiliesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('myMemberId: $myMemberId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MembersTable extends Members with TableInfo<$MembersTable, MemberRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MembersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _aliasMeta = const VerificationMeta('alias');
  @override
  late final GeneratedColumn<String> alias = GeneratedColumn<String>(
    'alias',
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
  static const VerificationMeta _colorIndexMeta = const VerificationMeta(
    'colorIndex',
  );
  @override
  late final GeneratedColumn<int> colorIndex = GeneratedColumn<int>(
    'color_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isOwnerMeta = const VerificationMeta(
    'isOwner',
  );
  @override
  late final GeneratedColumn<bool> isOwner = GeneratedColumn<bool>(
    'is_owner',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_owner" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    position,
    alias,
    name,
    colorIndex,
    isOwner,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'members';
  @override
  VerificationContext validateIntegrity(
    Insertable<MemberRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('alias')) {
      context.handle(
        _aliasMeta,
        alias.isAcceptableOrUnknown(data['alias']!, _aliasMeta),
      );
    } else if (isInserting) {
      context.missing(_aliasMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color_index')) {
      context.handle(
        _colorIndexMeta,
        colorIndex.isAcceptableOrUnknown(data['color_index']!, _colorIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_colorIndexMeta);
    }
    if (data.containsKey('is_owner')) {
      context.handle(
        _isOwnerMeta,
        isOwner.isAcceptableOrUnknown(data['is_owner']!, _isOwnerMeta),
      );
    } else if (isInserting) {
      context.missing(_isOwnerMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MemberRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MemberRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      alias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alias'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      colorIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_index'],
      )!,
      isOwner: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_owner'],
      )!,
    );
  }

  @override
  $MembersTable createAlias(String alias) {
    return $MembersTable(attachedDatabase, alias);
  }
}

class MemberRow extends DataClass implements Insertable<MemberRow> {
  final String id;

  /// 화면에 보일 순서.
  final int position;
  final String alias;
  final String name;
  final int colorIndex;
  final bool isOwner;
  const MemberRow({
    required this.id,
    required this.position,
    required this.alias,
    required this.name,
    required this.colorIndex,
    required this.isOwner,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['position'] = Variable<int>(position);
    map['alias'] = Variable<String>(alias);
    map['name'] = Variable<String>(name);
    map['color_index'] = Variable<int>(colorIndex);
    map['is_owner'] = Variable<bool>(isOwner);
    return map;
  }

  MembersCompanion toCompanion(bool nullToAbsent) {
    return MembersCompanion(
      id: Value(id),
      position: Value(position),
      alias: Value(alias),
      name: Value(name),
      colorIndex: Value(colorIndex),
      isOwner: Value(isOwner),
    );
  }

  factory MemberRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MemberRow(
      id: serializer.fromJson<String>(json['id']),
      position: serializer.fromJson<int>(json['position']),
      alias: serializer.fromJson<String>(json['alias']),
      name: serializer.fromJson<String>(json['name']),
      colorIndex: serializer.fromJson<int>(json['colorIndex']),
      isOwner: serializer.fromJson<bool>(json['isOwner']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'position': serializer.toJson<int>(position),
      'alias': serializer.toJson<String>(alias),
      'name': serializer.toJson<String>(name),
      'colorIndex': serializer.toJson<int>(colorIndex),
      'isOwner': serializer.toJson<bool>(isOwner),
    };
  }

  MemberRow copyWith({
    String? id,
    int? position,
    String? alias,
    String? name,
    int? colorIndex,
    bool? isOwner,
  }) => MemberRow(
    id: id ?? this.id,
    position: position ?? this.position,
    alias: alias ?? this.alias,
    name: name ?? this.name,
    colorIndex: colorIndex ?? this.colorIndex,
    isOwner: isOwner ?? this.isOwner,
  );
  MemberRow copyWithCompanion(MembersCompanion data) {
    return MemberRow(
      id: data.id.present ? data.id.value : this.id,
      position: data.position.present ? data.position.value : this.position,
      alias: data.alias.present ? data.alias.value : this.alias,
      name: data.name.present ? data.name.value : this.name,
      colorIndex: data.colorIndex.present
          ? data.colorIndex.value
          : this.colorIndex,
      isOwner: data.isOwner.present ? data.isOwner.value : this.isOwner,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MemberRow(')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('alias: $alias, ')
          ..write('name: $name, ')
          ..write('colorIndex: $colorIndex, ')
          ..write('isOwner: $isOwner')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, position, alias, name, colorIndex, isOwner);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MemberRow &&
          other.id == this.id &&
          other.position == this.position &&
          other.alias == this.alias &&
          other.name == this.name &&
          other.colorIndex == this.colorIndex &&
          other.isOwner == this.isOwner);
}

class MembersCompanion extends UpdateCompanion<MemberRow> {
  final Value<String> id;
  final Value<int> position;
  final Value<String> alias;
  final Value<String> name;
  final Value<int> colorIndex;
  final Value<bool> isOwner;
  final Value<int> rowid;
  const MembersCompanion({
    this.id = const Value.absent(),
    this.position = const Value.absent(),
    this.alias = const Value.absent(),
    this.name = const Value.absent(),
    this.colorIndex = const Value.absent(),
    this.isOwner = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MembersCompanion.insert({
    required String id,
    required int position,
    required String alias,
    required String name,
    required int colorIndex,
    required bool isOwner,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       position = Value(position),
       alias = Value(alias),
       name = Value(name),
       colorIndex = Value(colorIndex),
       isOwner = Value(isOwner);
  static Insertable<MemberRow> custom({
    Expression<String>? id,
    Expression<int>? position,
    Expression<String>? alias,
    Expression<String>? name,
    Expression<int>? colorIndex,
    Expression<bool>? isOwner,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (position != null) 'position': position,
      if (alias != null) 'alias': alias,
      if (name != null) 'name': name,
      if (colorIndex != null) 'color_index': colorIndex,
      if (isOwner != null) 'is_owner': isOwner,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MembersCompanion copyWith({
    Value<String>? id,
    Value<int>? position,
    Value<String>? alias,
    Value<String>? name,
    Value<int>? colorIndex,
    Value<bool>? isOwner,
    Value<int>? rowid,
  }) {
    return MembersCompanion(
      id: id ?? this.id,
      position: position ?? this.position,
      alias: alias ?? this.alias,
      name: name ?? this.name,
      colorIndex: colorIndex ?? this.colorIndex,
      isOwner: isOwner ?? this.isOwner,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (alias.present) {
      map['alias'] = Variable<String>(alias.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colorIndex.present) {
      map['color_index'] = Variable<int>(colorIndex.value);
    }
    if (isOwner.present) {
      map['is_owner'] = Variable<bool>(isOwner.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MembersCompanion(')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('alias: $alias, ')
          ..write('name: $name, ')
          ..write('colorIndex: $colorIndex, ')
          ..write('isOwner: $isOwner, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $EventsTable events = $EventsTable(this);
  late final $EventSharesTable eventShares = $EventSharesTable(this);
  late final $CalendarsTable calendars = $CalendarsTable(this);
  late final $FamiliesTable families = $FamiliesTable(this);
  late final $MembersTable members = $MembersTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    events,
    eventShares,
    calendars,
    families,
    members,
  ];
}

typedef $$EventsTableCreateCompanionBuilder = EventsCompanion Function({
  required String id,
  required String ownerId,
  required String title,
  required bool allDay,
  Value<String> place,
  Value<String> memo,
  Value<DateTime?> startAt,
  Value<DateTime?> endAt,
  Value<String?> startDate,
  Value<String?> endDate,
  Value<String?> calendarId,
  Value<String?> deviceEventId,
  Value<DateTime?> occurrenceStart,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> imported,
  Value<String?> seriesId,
  Value<bool> onServer,
  Value<bool> contentDirty,
  Value<bool> sharesDirty,
  Value<int> revision,
  Value<int?> reminder,
  Value<int> rowid,
});
typedef $$EventsTableUpdateCompanionBuilder = EventsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> title,
  Value<bool> allDay,
  Value<String> place,
  Value<String> memo,
  Value<DateTime?> startAt,
  Value<DateTime?> endAt,
  Value<String?> startDate,
  Value<String?> endDate,
  Value<String?> calendarId,
  Value<String?> deviceEventId,
  Value<DateTime?> occurrenceStart,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<bool> imported,
  Value<String?> seriesId,
  Value<bool> onServer,
  Value<bool> contentDirty,
  Value<bool> sharesDirty,
  Value<int> revision,
  Value<int?> reminder,
  Value<int> rowid,
});

class $$EventsTableFilterComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableFilterComposer({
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

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allDay => $composableBuilder(
    column: $table.allDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memo => $composableBuilder(
    column: $table.memo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calendarId => $composableBuilder(
    column: $table.calendarId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceEventId => $composableBuilder(
    column: $table.deviceEventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurrenceStart => $composableBuilder(
    column: $table.occurrenceStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get imported => $composableBuilder(
    column: $table.imported,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get seriesId => $composableBuilder(
    column: $table.seriesId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get onServer => $composableBuilder(
    column: $table.onServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get contentDirty => $composableBuilder(
    column: $table.contentDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sharesDirty => $composableBuilder(
    column: $table.sharesDirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reminder => $composableBuilder(
    column: $table.reminder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EventsTableOrderingComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableOrderingComposer({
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

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allDay => $composableBuilder(
    column: $table.allDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memo => $composableBuilder(
    column: $table.memo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calendarId => $composableBuilder(
    column: $table.calendarId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceEventId => $composableBuilder(
    column: $table.deviceEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurrenceStart => $composableBuilder(
    column: $table.occurrenceStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get imported => $composableBuilder(
    column: $table.imported,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get seriesId => $composableBuilder(
    column: $table.seriesId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onServer => $composableBuilder(
    column: $table.onServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get contentDirty => $composableBuilder(
    column: $table.contentDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sharesDirty => $composableBuilder(
    column: $table.sharesDirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reminder => $composableBuilder(
    column: $table.reminder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<bool> get allDay =>
      $composableBuilder(column: $table.allDay, builder: (column) => column);

  GeneratedColumn<String> get place =>
      $composableBuilder(column: $table.place, builder: (column) => column);

  GeneratedColumn<String> get memo =>
      $composableBuilder(column: $table.memo, builder: (column) => column);

  GeneratedColumn<DateTime> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => column);

  GeneratedColumn<String> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<String> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<String> get calendarId => $composableBuilder(
    column: $table.calendarId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceEventId => $composableBuilder(
    column: $table.deviceEventId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get occurrenceStart => $composableBuilder(
    column: $table.occurrenceStart,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get imported =>
      $composableBuilder(column: $table.imported, builder: (column) => column);

  GeneratedColumn<String> get seriesId =>
      $composableBuilder(column: $table.seriesId, builder: (column) => column);

  GeneratedColumn<bool> get onServer =>
      $composableBuilder(column: $table.onServer, builder: (column) => column);

  GeneratedColumn<bool> get contentDirty => $composableBuilder(
    column: $table.contentDirty,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get sharesDirty => $composableBuilder(
    column: $table.sharesDirty,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get reminder =>
      $composableBuilder(column: $table.reminder, builder: (column) => column);
}

class $$EventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventsTable,
          EventRow,
          $$EventsTableFilterComposer,
          $$EventsTableOrderingComposer,
          $$EventsTableAnnotationComposer,
          $$EventsTableCreateCompanionBuilder,
          $$EventsTableUpdateCompanionBuilder,
          (EventRow, BaseReferences<_$AppDatabase, $EventsTable, EventRow>),
          EventRow,
          PrefetchHooks Function()
        > {
  $$EventsTableTableManager(_$AppDatabase db, $EventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<bool> allDay = const Value.absent(),
                Value<String> place = const Value.absent(),
                Value<String> memo = const Value.absent(),
                Value<DateTime?> startAt = const Value.absent(),
                Value<DateTime?> endAt = const Value.absent(),
                Value<String?> startDate = const Value.absent(),
                Value<String?> endDate = const Value.absent(),
                Value<String?> calendarId = const Value.absent(),
                Value<String?> deviceEventId = const Value.absent(),
                Value<DateTime?> occurrenceStart = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> imported = const Value.absent(),
                Value<String?> seriesId = const Value.absent(),
                Value<bool> onServer = const Value.absent(),
                Value<bool> contentDirty = const Value.absent(),
                Value<bool> sharesDirty = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int?> reminder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventsCompanion(
                id: id,
                ownerId: ownerId,
                title: title,
                allDay: allDay,
                place: place,
                memo: memo,
                startAt: startAt,
                endAt: endAt,
                startDate: startDate,
                endDate: endDate,
                calendarId: calendarId,
                deviceEventId: deviceEventId,
                occurrenceStart: occurrenceStart,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                imported: imported,
                seriesId: seriesId,
                onServer: onServer,
                contentDirty: contentDirty,
                sharesDirty: sharesDirty,
                revision: revision,
                reminder: reminder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String title,
                required bool allDay,
                Value<String> place = const Value.absent(),
                Value<String> memo = const Value.absent(),
                Value<DateTime?> startAt = const Value.absent(),
                Value<DateTime?> endAt = const Value.absent(),
                Value<String?> startDate = const Value.absent(),
                Value<String?> endDate = const Value.absent(),
                Value<String?> calendarId = const Value.absent(),
                Value<String?> deviceEventId = const Value.absent(),
                Value<DateTime?> occurrenceStart = const Value.absent(),
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> imported = const Value.absent(),
                Value<String?> seriesId = const Value.absent(),
                Value<bool> onServer = const Value.absent(),
                Value<bool> contentDirty = const Value.absent(),
                Value<bool> sharesDirty = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int?> reminder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventsCompanion.insert(
                id: id,
                ownerId: ownerId,
                title: title,
                allDay: allDay,
                place: place,
                memo: memo,
                startAt: startAt,
                endAt: endAt,
                startDate: startDate,
                endDate: endDate,
                calendarId: calendarId,
                deviceEventId: deviceEventId,
                occurrenceStart: occurrenceStart,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                imported: imported,
                seriesId: seriesId,
                onServer: onServer,
                contentDirty: contentDirty,
                sharesDirty: sharesDirty,
                revision: revision,
                reminder: reminder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EventsTable, EventRow>(table),
                  BaseReferences<_$AppDatabase, $EventsTable, EventRow>(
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

typedef $$EventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventsTable,
      EventRow,
      $$EventsTableFilterComposer,
      $$EventsTableOrderingComposer,
      $$EventsTableAnnotationComposer,
      $$EventsTableCreateCompanionBuilder,
      $$EventsTableUpdateCompanionBuilder,
      (EventRow, BaseReferences<_$AppDatabase, $EventsTable, EventRow>),
      EventRow,
      PrefetchHooks Function()
    >;
typedef $$EventSharesTableCreateCompanionBuilder =
    EventSharesCompanion Function({
      required String eventId,
      required String memberId,
      Value<bool> confirmRequested,
      Value<bool> confirmed,
      Value<bool> declined,
      Value<bool> confirmDirty,
      Value<int> rowid,
    });
typedef $$EventSharesTableUpdateCompanionBuilder =
    EventSharesCompanion Function({
      Value<String> eventId,
      Value<String> memberId,
      Value<bool> confirmRequested,
      Value<bool> confirmed,
      Value<bool> declined,
      Value<bool> confirmDirty,
      Value<int> rowid,
    });

class $$EventSharesTableFilterComposer
    extends Composer<_$AppDatabase, $EventSharesTable> {
  $$EventSharesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get confirmRequested => $composableBuilder(
    column: $table.confirmRequested,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get confirmed => $composableBuilder(
    column: $table.confirmed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get declined => $composableBuilder(
    column: $table.declined,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get confirmDirty => $composableBuilder(
    column: $table.confirmDirty,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EventSharesTableOrderingComposer
    extends Composer<_$AppDatabase, $EventSharesTable> {
  $$EventSharesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get confirmRequested => $composableBuilder(
    column: $table.confirmRequested,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get confirmed => $composableBuilder(
    column: $table.confirmed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get declined => $composableBuilder(
    column: $table.declined,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get confirmDirty => $composableBuilder(
    column: $table.confirmDirty,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EventSharesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventSharesTable> {
  $$EventSharesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<bool> get confirmRequested => $composableBuilder(
    column: $table.confirmRequested,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get confirmed =>
      $composableBuilder(column: $table.confirmed, builder: (column) => column);

  GeneratedColumn<bool> get declined =>
      $composableBuilder(column: $table.declined, builder: (column) => column);

  GeneratedColumn<bool> get confirmDirty => $composableBuilder(
    column: $table.confirmDirty,
    builder: (column) => column,
  );
}

class $$EventSharesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventSharesTable,
          EventShare,
          $$EventSharesTableFilterComposer,
          $$EventSharesTableOrderingComposer,
          $$EventSharesTableAnnotationComposer,
          $$EventSharesTableCreateCompanionBuilder,
          $$EventSharesTableUpdateCompanionBuilder,
          (
            EventShare,
            BaseReferences<_$AppDatabase, $EventSharesTable, EventShare>,
          ),
          EventShare,
          PrefetchHooks Function()
        > {
  $$EventSharesTableTableManager(_$AppDatabase db, $EventSharesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventSharesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventSharesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventSharesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> eventId = const Value.absent(),
                Value<String> memberId = const Value.absent(),
                Value<bool> confirmRequested = const Value.absent(),
                Value<bool> confirmed = const Value.absent(),
                Value<bool> declined = const Value.absent(),
                Value<bool> confirmDirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventSharesCompanion(
                eventId: eventId,
                memberId: memberId,
                confirmRequested: confirmRequested,
                confirmed: confirmed,
                declined: declined,
                confirmDirty: confirmDirty,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String eventId,
                required String memberId,
                Value<bool> confirmRequested = const Value.absent(),
                Value<bool> confirmed = const Value.absent(),
                Value<bool> declined = const Value.absent(),
                Value<bool> confirmDirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventSharesCompanion.insert(
                eventId: eventId,
                memberId: memberId,
                confirmRequested: confirmRequested,
                confirmed: confirmed,
                declined: declined,
                confirmDirty: confirmDirty,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EventSharesTable, EventShare>(table),
                  BaseReferences<_$AppDatabase, $EventSharesTable, EventShare>(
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

typedef $$EventSharesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventSharesTable,
      EventShare,
      $$EventSharesTableFilterComposer,
      $$EventSharesTableOrderingComposer,
      $$EventSharesTableAnnotationComposer,
      $$EventSharesTableCreateCompanionBuilder,
      $$EventSharesTableUpdateCompanionBuilder,
      (
        EventShare,
        BaseReferences<_$AppDatabase, $EventSharesTable, EventShare>,
      ),
      EventShare,
      PrefetchHooks Function()
    >;
typedef $$CalendarsTableCreateCompanionBuilder = CalendarsCompanion Function({
  required String id,
  required String ownerId,
  required String name,
  required String deviceCalendarId,
  Value<int> rowid,
});
typedef $$CalendarsTableUpdateCompanionBuilder = CalendarsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> name,
  Value<String> deviceCalendarId,
  Value<int> rowid,
});

class $$CalendarsTableFilterComposer
    extends Composer<_$AppDatabase, $CalendarsTable> {
  $$CalendarsTableFilterComposer({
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

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceCalendarId => $composableBuilder(
    column: $table.deviceCalendarId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CalendarsTableOrderingComposer
    extends Composer<_$AppDatabase, $CalendarsTable> {
  $$CalendarsTableOrderingComposer({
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

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceCalendarId => $composableBuilder(
    column: $table.deviceCalendarId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CalendarsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CalendarsTable> {
  $$CalendarsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get deviceCalendarId => $composableBuilder(
    column: $table.deviceCalendarId,
    builder: (column) => column,
  );
}

class $$CalendarsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CalendarsTable,
          Calendar,
          $$CalendarsTableFilterComposer,
          $$CalendarsTableOrderingComposer,
          $$CalendarsTableAnnotationComposer,
          $$CalendarsTableCreateCompanionBuilder,
          $$CalendarsTableUpdateCompanionBuilder,
          (Calendar, BaseReferences<_$AppDatabase, $CalendarsTable, Calendar>),
          Calendar,
          PrefetchHooks Function()
        > {
  $$CalendarsTableTableManager(_$AppDatabase db, $CalendarsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CalendarsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CalendarsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CalendarsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> deviceCalendarId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CalendarsCompanion(
                id: id,
                ownerId: ownerId,
                name: name,
                deviceCalendarId: deviceCalendarId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String name,
                required String deviceCalendarId,
                Value<int> rowid = const Value.absent(),
              }) => CalendarsCompanion.insert(
                id: id,
                ownerId: ownerId,
                name: name,
                deviceCalendarId: deviceCalendarId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CalendarsTable, Calendar>(table),
                  BaseReferences<_$AppDatabase, $CalendarsTable, Calendar>(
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

typedef $$CalendarsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CalendarsTable,
      Calendar,
      $$CalendarsTableFilterComposer,
      $$CalendarsTableOrderingComposer,
      $$CalendarsTableAnnotationComposer,
      $$CalendarsTableCreateCompanionBuilder,
      $$CalendarsTableUpdateCompanionBuilder,
      (Calendar, BaseReferences<_$AppDatabase, $CalendarsTable, Calendar>),
      Calendar,
      PrefetchHooks Function()
    >;
typedef $$FamiliesTableCreateCompanionBuilder = FamiliesCompanion Function({
  required String id,
  required String name,
  required String myMemberId,
  Value<int> rowid,
});
typedef $$FamiliesTableUpdateCompanionBuilder = FamiliesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> myMemberId,
  Value<int> rowid,
});

class $$FamiliesTableFilterComposer
    extends Composer<_$AppDatabase, $FamiliesTable> {
  $$FamiliesTableFilterComposer({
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

  ColumnFilters<String> get myMemberId => $composableBuilder(
    column: $table.myMemberId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FamiliesTableOrderingComposer
    extends Composer<_$AppDatabase, $FamiliesTable> {
  $$FamiliesTableOrderingComposer({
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

  ColumnOrderings<String> get myMemberId => $composableBuilder(
    column: $table.myMemberId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FamiliesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FamiliesTable> {
  $$FamiliesTableAnnotationComposer({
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

  GeneratedColumn<String> get myMemberId => $composableBuilder(
    column: $table.myMemberId,
    builder: (column) => column,
  );
}

class $$FamiliesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FamiliesTable,
          FamilyRow,
          $$FamiliesTableFilterComposer,
          $$FamiliesTableOrderingComposer,
          $$FamiliesTableAnnotationComposer,
          $$FamiliesTableCreateCompanionBuilder,
          $$FamiliesTableUpdateCompanionBuilder,
          (FamilyRow, BaseReferences<_$AppDatabase, $FamiliesTable, FamilyRow>),
          FamilyRow,
          PrefetchHooks Function()
        > {
  $$FamiliesTableTableManager(_$AppDatabase db, $FamiliesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FamiliesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FamiliesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FamiliesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> myMemberId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FamiliesCompanion(
                id: id,
                name: name,
                myMemberId: myMemberId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String myMemberId,
                Value<int> rowid = const Value.absent(),
              }) => FamiliesCompanion.insert(
                id: id,
                name: name,
                myMemberId: myMemberId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FamiliesTable, FamilyRow>(table),
                  BaseReferences<_$AppDatabase, $FamiliesTable, FamilyRow>(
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

typedef $$FamiliesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FamiliesTable,
      FamilyRow,
      $$FamiliesTableFilterComposer,
      $$FamiliesTableOrderingComposer,
      $$FamiliesTableAnnotationComposer,
      $$FamiliesTableCreateCompanionBuilder,
      $$FamiliesTableUpdateCompanionBuilder,
      (FamilyRow, BaseReferences<_$AppDatabase, $FamiliesTable, FamilyRow>),
      FamilyRow,
      PrefetchHooks Function()
    >;
typedef $$MembersTableCreateCompanionBuilder = MembersCompanion Function({
  required String id,
  required int position,
  required String alias,
  required String name,
  required int colorIndex,
  required bool isOwner,
  Value<int> rowid,
});
typedef $$MembersTableUpdateCompanionBuilder = MembersCompanion Function({
  Value<String> id,
  Value<int> position,
  Value<String> alias,
  Value<String> name,
  Value<int> colorIndex,
  Value<bool> isOwner,
  Value<int> rowid,
});

class $$MembersTableFilterComposer
    extends Composer<_$AppDatabase, $MembersTable> {
  $$MembersTableFilterComposer({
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

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get alias => $composableBuilder(
    column: $table.alias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorIndex => $composableBuilder(
    column: $table.colorIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOwner => $composableBuilder(
    column: $table.isOwner,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MembersTableOrderingComposer
    extends Composer<_$AppDatabase, $MembersTable> {
  $$MembersTableOrderingComposer({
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

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alias => $composableBuilder(
    column: $table.alias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorIndex => $composableBuilder(
    column: $table.colorIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOwner => $composableBuilder(
    column: $table.isOwner,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MembersTableAnnotationComposer
    extends Composer<_$AppDatabase, $MembersTable> {
  $$MembersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get colorIndex => $composableBuilder(
    column: $table.colorIndex,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isOwner =>
      $composableBuilder(column: $table.isOwner, builder: (column) => column);
}

class $$MembersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MembersTable,
          MemberRow,
          $$MembersTableFilterComposer,
          $$MembersTableOrderingComposer,
          $$MembersTableAnnotationComposer,
          $$MembersTableCreateCompanionBuilder,
          $$MembersTableUpdateCompanionBuilder,
          (MemberRow, BaseReferences<_$AppDatabase, $MembersTable, MemberRow>),
          MemberRow,
          PrefetchHooks Function()
        > {
  $$MembersTableTableManager(_$AppDatabase db, $MembersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MembersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MembersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MembersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> alias = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> colorIndex = const Value.absent(),
                Value<bool> isOwner = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MembersCompanion(
                id: id,
                position: position,
                alias: alias,
                name: name,
                colorIndex: colorIndex,
                isOwner: isOwner,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int position,
                required String alias,
                required String name,
                required int colorIndex,
                required bool isOwner,
                Value<int> rowid = const Value.absent(),
              }) => MembersCompanion.insert(
                id: id,
                position: position,
                alias: alias,
                name: name,
                colorIndex: colorIndex,
                isOwner: isOwner,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MembersTable, MemberRow>(table),
                  BaseReferences<_$AppDatabase, $MembersTable, MemberRow>(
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

typedef $$MembersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MembersTable,
      MemberRow,
      $$MembersTableFilterComposer,
      $$MembersTableOrderingComposer,
      $$MembersTableAnnotationComposer,
      $$MembersTableCreateCompanionBuilder,
      $$MembersTableUpdateCompanionBuilder,
      (MemberRow, BaseReferences<_$AppDatabase, $MembersTable, MemberRow>),
      MemberRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$EventsTableTableManager get events =>
      $$EventsTableTableManager(_db, _db.events);
  $$EventSharesTableTableManager get eventShares =>
      $$EventSharesTableTableManager(_db, _db.eventShares);
  $$CalendarsTableTableManager get calendars =>
      $$CalendarsTableTableManager(_db, _db.calendars);
  $$FamiliesTableTableManager get families =>
      $$FamiliesTableTableManager(_db, _db.families);
  $$MembersTableTableManager get members =>
      $$MembersTableTableManager(_db, _db.members);
}
