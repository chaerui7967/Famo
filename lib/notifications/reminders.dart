import '../models.dart';

/// 휴대폰에 예약할 알림 하나.
typedef Reminder = ({String eventId, DateTime at, String title, String body});

/// 고를 수 있는 알림. 값은 시작 몇 분 전인지다. 종일 일정은 그날 0시가 시작이다.
Map<int?, String> reminderChoices({required bool allDay}) => {
  null: '없음',
  if (allDay) ...{
    -9 * 60: '당일 오전 9시',
    15 * 60: '전날 오전 9시',
  } else ...{
    0: '시작할 때',
    10: '10분 전',
    30: '30분 전',
    60: '1시간 전',
    24 * 60: '하루 전',
  },
};

String reminderLabel(int? minutes, {required bool allDay}) =>
    reminderChoices(allDay: allDay)[minutes] ??
    // 가족이 종일로 바꾸거나 시각을 정한 일정이다.
    (allDay ? '전날 밤' : '시작한 뒤');

/// 종일을 켜거나 끌 때 뜻이 통하는 알림으로 바꾼다.
int? reminderFor(int? minutes, {required bool allDay}) =>
    reminderChoices(allDay: allDay).containsKey(minutes)
    ? minutes
    : allDay
    ? -9 * 60
    : 10;

/// [now] 뒤에 울릴 알림을 가까운 순서로 [max]개까지 고른다.
///
/// 아이폰은 앱마다 64개까지만 예약할 수 있다. 앱을 열 때마다 다시 채운다.
List<Reminder> upcomingReminders(
  Iterable<CalendarEvent> events,
  DateTime now, {
  int max = 50,
}) {
  final found = <Reminder>[
    for (final e in events)
      if (e.reminder case final minutes?)
        (
          eventId: e.id,
          at: DateTime(
            e.start.year,
            e.start.month,
            e.start.day,
            e.start.hour,
            e.start.minute - minutes,
          ),
          title: e.title,
          body: [e.periodLabel, if (e.place.isNotEmpty) e.place].join('\n'),
        ),
  ].where((r) => r.at.isAfter(now)).toList();
  found.sort((a, b) {
    final byTime = a.at.compareTo(b.at);
    return byTime != 0 ? byTime : a.eventId.compareTo(b.eventId);
  });
  return found.take(max).toList();
}
