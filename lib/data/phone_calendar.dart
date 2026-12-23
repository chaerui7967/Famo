import 'package:device_calendar_plus/device_calendar_plus.dart';

enum PhonePermission { granted, notAsked, denied }

class PhoneCalendarInfo {
  const PhoneCalendarInfo({
    required this.id,
    required this.name,
    required this.account,
    this.color,
    this.suggested = true,
  });

  final String id;
  final String name;

  /// 어느 계정의 달력인지 알려주는 문구.
  final String account;

  /// 0xAARRGGBB.
  final int? color;

  /// 처음 열었을 때 미리 골라 둘지.
  final bool suggested;
}

/// 휴대폰 달력의 일정. 반복 일정은 회차마다 하나씩이다.
class PhoneEvent {
  const PhoneEvent({
    required this.calendarId,
    required this.eventId,
    required this.title,
    required this.start,
    required this.end,
    this.allDay = false,
    this.place = '',
    this.memo = '',
    this.recurring = false,
  });

  final String calendarId;

  /// 반복 일정은 모든 회차가 같은 값을 쓴다.
  final String eventId;
  final String title;
  final DateTime start;

  /// 종일 일정이면 마지막 날(그날 포함).
  final DateTime end;
  final bool allDay;
  final String place;
  final String memo;
  final bool recurring;
}

/// 휴대폰 기본 달력.
abstract interface class PhoneCalendar {
  /// 묻지 않고 지금 상태만 본다.
  Future<PhonePermission> permission();
  Future<PhonePermission> requestPermission();
  Future<void> openSettings();
  Future<List<PhoneCalendarInfo>> calendars();

  /// [from] 이상 [to] 미만과 겹치는 일정.
  Future<List<PhoneEvent>> events(DateTime from, DateTime to);
}

class DevicePhoneCalendar implements PhoneCalendar {
  final _plugin = DeviceCalendar.instance;

  @override
  Future<PhonePermission> permission() async =>
      _permission(await _plugin.hasPermissions());

  @override
  Future<PhonePermission> requestPermission() async =>
      _permission(await _plugin.requestPermissions());

  PhonePermission _permission(CalendarPermissionStatus status) =>
      switch (status) {
        CalendarPermissionStatus.granted => PhonePermission.granted,
        // 쓰기만 허용된 상태에서는 읽기 권한을 다시 물을 수 있다.
        CalendarPermissionStatus.notDetermined ||
        CalendarPermissionStatus.writeOnly => PhonePermission.notAsked,
        CalendarPermissionStatus.denied ||
        CalendarPermissionStatus.restricted => PhonePermission.denied,
      };

  @override
  Future<void> openSettings() => _plugin.openAppSettings();

  @override
  Future<List<PhoneCalendarInfo>> calendars() async => [
    for (final c in await _plugin.listCalendars())
      PhoneCalendarInfo(
        id: c.id,
        name: c.name,
        account: accountLabel(c.accountType, c.accountName),
        color: c.color?.toARGB32(),
        // 공휴일이나 구독 달력은 읽기 전용이다. 직접 고를 때만 가져온다.
        suggested: !c.readOnly && !c.hidden,
      ),
  ];

  @override
  Future<List<PhoneEvent>> events(DateTime from, DateTime to) async => [
    for (final e in await _plugin.listEvents(from, to))
      if (e.status != EventStatus.canceled) phoneEventFrom(e),
  ];
}

String accountLabel(String? type, String? name) {
  final account = name?.trim() ?? '';
  return switch (type?.toLowerCase()) {
    'local' => '휴대폰에 저장된 달력',
    'com.google' => account.isEmpty ? '구글 계정' : '구글 $account',
    _ => account.isEmpty ? '휴대폰 달력' : account,
  };
}

PhoneEvent phoneEventFrom(Event e) {
  final title = e.title.trim();
  var start = e.startDate;
  var end = e.endDate;
  if (e.isAllDay) {
    // 휴대폰은 끝 날짜를 "그 전날까지"로 준다. 우리는 마지막 날을 저장한다.
    start = DateTime(start.year, start.month, start.day);
    end = DateTime(end.year, end.month, end.day - 1);
  }
  if (end.isBefore(start)) end = start;
  return PhoneEvent(
    calendarId: e.calendarId,
    eventId: e.eventId,
    title: title.isEmpty ? '(제목 없음)' : title,
    start: start,
    end: end,
    allDay: e.isAllDay,
    place: e.location?.trim() ?? '',
    memo: e.description?.trim() ?? '',
    recurring: e.isRecurring,
  );
}
