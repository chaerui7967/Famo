import 'dates.dart';
import 'theme.dart';

class Member {
  const Member({
    required this.id,
    required this.alias,
    required this.colorIndex,
  });

  final String id;

  /// 내가 부르는 이름.
  final String alias;
  final int colorIndex;

  String get initial =>
      alias.isEmpty ? '?' : String.fromCharCode(alias.runes.first);
  MemberColor get color => memberColors[colorIndex % memberColors.length];
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.start,
    required this.end,
    this.allDay = false,
    this.sharedWith = const {},
  });

  final String id;
  final String ownerId;
  final String title;

  /// 휴대폰 시간대 기준. 종일 일정은 날짜만 쓴다.
  final DateTime start;

  /// 종일 일정이면 마지막 날(그날 포함).
  final DateTime end;
  final bool allDay;
  final Set<String> sharedWith;

  String get timeLabel => allDay ? '하루 종일' : timeText(start);
}

/// 홈에 보일 일정을 고른다. [shownMemberIds]는 이름이 켜진 구성원이다.
///
/// 가족 일정은 나에게 공유된 것만 남긴다. 실제 차단은 서버가 하고(HANDOFF 3번),
/// 여기서는 잘못 섞여 들어온 일정이 화면에 나오지 않게 한 번 더 거른다.
List<CalendarEvent> visibleEvents(
  Iterable<CalendarEvent> events, {
  required String myId,
  required Set<String> shownMemberIds,
}) {
  return events
      .where((e) => shownMemberIds.contains(e.ownerId))
      .where((e) => e.ownerId == myId || e.sharedWith.contains(myId))
      .toList()
    ..sort((a, b) {
      if (a.allDay != b.allDay) return a.allDay ? -1 : 1;
      return a.start.compareTo(b.start);
    });
}
