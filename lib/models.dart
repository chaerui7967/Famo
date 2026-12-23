import 'dates.dart';
import 'theme.dart';

class Member {
  const Member({
    required this.id,
    required this.alias,
    required this.colorIndex,
    this.name = '',
    this.isOwner = false,
  });

  final String id;

  /// 내가 부르는 이름.
  final String alias;
  final int colorIndex;

  /// 본인이 정한 이름.
  final String name;

  /// 가족을 만든 사람. 초대 코드를 만들 수 있다.
  final bool isOwner;

  String get initial =>
      alias.isEmpty ? '?' : String.fromCharCode(alias.runes.first);
  MemberColor get color => memberColors[colorIndex % memberColors.length];
}

const maxFamilyMembers = 10;

// 서버 표의 글자 수 제한과 같다.
const maxTitleLength = 200;
const maxPlaceLength = 300;
const maxMemoLength = 10000;

class Family {
  const Family({
    required this.id,
    required this.name,
    required this.myId,
    required this.members,
  });

  /// 아직 가족에 들어가지 않고 혼자 쓰는 상태.
  static const solo = Family(
    id: '',
    name: '',
    myId: soloId,
    members: [Member(id: soloId, alias: '나', colorIndex: 0)],
  );

  /// 혼자 쓸 때 만든 일정의 주인. 가족에 들어가면 내 구성원 id로 바꾼다.
  static const soloId = 'me';

  final String id;
  final String name;
  final String myId;

  /// 나를 포함하고, 내가 맨 앞이다.
  final List<Member> members;

  bool get isSolo => id.isEmpty;
}

/// 검색으로 찾은 장소. 이름이 없는 곳은 [name]에 주소가 들어온다.
class Place {
  const Place({required this.name, this.address = ''});

  final String name;
  final String address;

  /// 일정의 장소 칸에 적을 글.
  String get text => address.isEmpty ? name : '$name, $address';
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.start,
    required this.end,
    this.allDay = false,
    this.place = '',
    this.memo = '',
    this.sharedWith = const {},
    this.confirmRequested = const {},
    this.confirmed = const {},
    this.declined = const {},
    this.imported = false,
    this.recurring = false,
    this.reminder,
  });

  final String id;
  final String ownerId;
  final String title;

  /// 휴대폰 시간대 기준. 종일 일정은 날짜만 쓴다.
  final DateTime start;

  /// 종일 일정이면 마지막 날(그날 포함).
  final DateTime end;
  final bool allDay;

  /// 장소와 메모는 없으면 빈 문자열이다.
  final String place;
  final String memo;
  final Set<String> sharedWith;

  /// 공유받은 가족 중 확인을 요청받은 사람, 확인한 사람, 못 간다고 답한 사람.
  /// 받은 일정에는 나에 대한 것만 들어 있다.
  final Set<String> confirmRequested;
  final Set<String> confirmed;
  final Set<String> declined;

  /// [myId]가 아직 답하지 않은 확인 요청이 있는지.
  bool waitsFor(String myId) =>
      ownerId != myId &&
      confirmRequested.contains(myId) &&
      !confirmed.contains(myId) &&
      !declined.contains(myId);

  /// 확인을 요청했지만 아직 답이 없는 가족.
  Set<String> get unanswered =>
      confirmRequested.difference(confirmed).difference(declined);

  bool samePeriodAs(CalendarEvent other) =>
      allDay == other.allDay && start == other.start && end == other.end;

  /// 휴대폰 달력에서 가져온 일정. 원본이 휴대폰에 있어 앱에서 고치지 않는다.
  final bool imported;

  /// 가져온 반복 일정의 한 회차.
  final bool recurring;

  /// 시작 몇 분 전에 알릴지. 없으면 알리지 않는다.
  /// 사람마다 다르므로 이 휴대폰에만 두고 서버에 보내지 않는다.
  final int? reminder;

  /// 달력에 표시할 마지막 날. 자정에 끝나면 그 전날까지다.
  DateTime get lastDay => allDay || end == start
      ? dateOnly(end)
      : dateOnly(end.subtract(const Duration(microseconds: 1)));

  /// [from] 이상 [to] 미만과 겹치는지.
  bool overlaps(DateTime from, DateTime to) =>
      start.isBefore(to) &&
      DateTime(lastDay.year, lastDay.month, lastDay.day + 1).isAfter(from);

  CalendarEvent copyWith({
    String? title,
    DateTime? start,
    DateTime? end,
    bool? allDay,
    String? place,
    String? memo,
    Set<String>? sharedWith,
    Set<String>? confirmRequested,
    Set<String>? confirmed,
    Set<String>? declined,
    int? Function()? reminder,
  }) => CalendarEvent(
    id: id,
    ownerId: ownerId,
    title: title ?? this.title,
    start: start ?? this.start,
    end: end ?? this.end,
    allDay: allDay ?? this.allDay,
    place: place ?? this.place,
    memo: memo ?? this.memo,
    sharedWith: sharedWith ?? this.sharedWith,
    // 공유를 푼 사람에게는 요청도 없다.
    confirmRequested: (confirmRequested ?? this.confirmRequested).intersection(
      sharedWith ?? this.sharedWith,
    ),
    confirmed: (confirmed ?? this.confirmed).intersection(
      sharedWith ?? this.sharedWith,
    ),
    declined: (declined ?? this.declined).intersection(
      sharedWith ?? this.sharedWith,
    ),
    imported: imported,
    recurring: recurring,
    reminder: reminder == null ? this.reminder : reminder(),
  );

  /// 목록에서 [day]에 보일 시각. 여러 날에 걸치면 날마다 다르다.
  String timeLabelOn(DateTime day) {
    if (allDay) return '하루 종일';
    if (day == dateOnly(start)) return timeText(start);
    return day == dateOnly(end) ? '~${timeText(end)}' : '하루 종일';
  }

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
  String get shareText => [
    title,
    '${start.year}년 $periodLabel',
    if (place.isNotEmpty) '장소: $place',
    if (memo.isNotEmpty) memo,
  ].join('\n');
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
