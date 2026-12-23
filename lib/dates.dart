const weekdayNames = ['일', '월', '화', '수', '목', '금', '토'];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 일요일이 0.
int weekdayIndex(DateTime d) => d.weekday % 7;

String dayLabel(DateTime d) =>
    '${d.month}월 ${d.day}일 ${weekdayNames[weekdayIndex(d)]}요일';

String timeText(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:'
    '${d.minute.toString().padLeft(2, '0')}';

/// 그 달을 덮는 날짜들. 일요일에 시작하고 길이는 7의 배수다.
List<DateTime> monthCells(DateTime month) {
  final lead = weekdayIndex(DateTime(month.year, month.month));
  final days = DateTime(month.year, month.month + 1, 0).day;
  final count = ((lead + days) / 7).ceil() * 7;
  return [
    for (var i = 0; i < count; i++)
      DateTime(month.year, month.month, i - lead + 1),
  ];
}

/// 날짜가 고정된 공휴일만 안다.
/// TODO: 설날, 추석, 부처님오신날, 대체공휴일은 공휴일 데이터를 넣을 때 추가한다.
bool isHoliday(DateTime d) => const {
  (1, 1),
  (3, 1),
  (5, 5),
  (6, 6),
  (8, 15),
  (10, 3),
  (10, 9),
  (12, 25),
}.contains((d.month, d.day));

/// 저장과 전송에 쓰는 yyyy-MM-dd.
String dateText(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
