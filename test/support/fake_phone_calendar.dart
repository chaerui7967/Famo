import 'package:famo/data/phone_calendar.dart';

/// 휴대폰 달력 흉내. 기본은 아직 권한을 묻지 않은 상태다.
class FakePhoneCalendar implements PhoneCalendar {
  FakePhoneCalendar({
    this.status = PhonePermission.notAsked,
    this.afterRequest = PhonePermission.granted,
    this.calendarList = const [],
    this.eventList = const [],
  });

  PhonePermission status;
  PhonePermission afterRequest;
  List<PhoneCalendarInfo> calendarList;
  List<PhoneEvent> eventList;
  bool failReads = false;
  int requests = 0;
  int settingsOpened = 0;

  @override
  Future<PhonePermission> permission() async => status;

  @override
  Future<PhonePermission> requestPermission() async {
    requests++;
    return status = afterRequest;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<List<PhoneCalendarInfo>> calendars() async {
    if (failReads) throw StateError('읽기 실패');
    return calendarList;
  }

  @override
  Future<List<PhoneEvent>> events(DateTime from, DateTime to) async {
    if (failReads) throw StateError('읽기 실패');
    return eventList;
  }
}
