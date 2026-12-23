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

  CalendarEvent copyWith({
    String? title,
    DateTime? start,
    DateTime? end,
    bool? allDay,
    Set<String>? sharedWith,
  }) => CalendarEvent(
    id: id,
    ownerId: ownerId,
    title: title ?? this.title,
    start: start ?? this.start,
    end: end ?? this.end,
    allDay: allDay ?? this.allDay,
    sharedWith: sharedWith ?? this.sharedWith,
  );

  String get timeLabel => allDay ? '하루 종일' : timeText(start);

  /// 예: 12월 25일 금요일 18:00~19:00
  String get periodLabel {
    final sameDay = dateOnly(start) == dateOnly(end);
    if (allDay) {
      return sameDay
          ? '${dayLabel(start)} 하루 종일'
          : '${dayLabel(start)} ~ ${dayLabel(end)}';
    }
    final from = '${dayLabel(start)} ${timeText(start)}';
    if (start == end) return from;
    return sameDay
        ? '$from~${timeText(end)}'
        : '$from ~ ${dayLabel(end)} ${timeText(end)}';
  }

  /// 카카오톡 등으로 보낼 글.
  String get shareText => '$title\n${start.year}년 $periodLabel';
}

/// [ids]에 든 사람의 별칭을 가족 순서대로 잇는다. 없으면 빈 문자열이다.
String aliasesOf(Iterable<Member> members, Set<String> ids) =>
    members.where((m) => ids.contains(m.id)).map((m) => m.alias).join(', ');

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
