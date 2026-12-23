import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../dates.dart';
import '../models.dart';
import '../theme.dart';

class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.selected,
    required this.today,
    required this.eventsByDay,
    required this.membersById,
    required this.maxHeight,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final Map<DateTime, List<CalendarEvent>> eventsByDay;
  final Map<String, Member> membersById;
  final double maxHeight;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final cells = monthCells(month);
    final weeks = cells.length ~/ 7;
    // 6주짜리 달은 줄을 조금 낮춘다. 62까지는 일정 두 줄이 들어간다.
    final rowHeight = math.min(weeks > 5 ? 62.0 : 68.0, maxHeight / weeks);

    // 칸 크기가 정해져 있어 글자 크기 설정을 따라가지 않는다.
    // 큰 글자가 필요한 사람은 아래 목록에서 같은 내용을 본다.
    return MediaQuery.withNoTextScaling(
      child: Material(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
          child: Column(
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Text(
                          weekdayNames[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            height: 20 / 12,
                            color: switch (i) {
                              0 => FamoColors.holiday,
                              6 => FamoColors.primary,
                              _ => FamoColors.subText,
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (var w = 0; w < weeks; w++)
                SizedBox(
                  height: rowHeight,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final d in cells.skip(w * 7).take(7))
                        Expanded(child: _cell(d, rowHeight)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(DateTime day, double height) {
    final events = eventsByDay[day] ?? const <CalendarEvent>[];
    // 구분선 1 + 위 여백 3 + 날짜 22를 뺀 자리에 한 줄 17(간격 2 + 15)씩 넣는다.
    final slots = math.max(1, (height - 26) ~/ 17);
    final shown = events.length <= slots ? events.length : slots - 1;
    final isToday = day == today;
    final isSelected = day == selected;
    final weekday = weekdayIndex(day);

    final Color numberColor;
    if (isToday) {
      numberColor = Colors.white;
    } else if (day.month != month.month) {
      numberColor = FamoColors.outsideMonth;
    } else if (weekday == 0 || isHoliday(day)) {
      numberColor = FamoColors.holiday;
    } else if (weekday == 6) {
      numberColor = FamoColors.primary;
    } else {
      numberColor = FamoColors.text;
    }

    return Semantics(
      key: ValueKey(day),
      button: true,
      selected: isSelected,
      label:
          '${dayLabel(day)}${isToday ? ', 오늘' : ''}, 일정 ${events.length}개',
      excludeSemantics: true,
      onTap: () => onSelect(day),
      child: InkWell(
        onTap: () => onSelect(day),
        child: Ink(
          decoration: BoxDecoration(
            color: isSelected ? FamoColors.selectedDay : Colors.white,
            border: const Border(top: BorderSide(color: FamoColors.divider)),
          ),
          padding: const EdgeInsets.fromLTRB(1, 3, 1, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isToday ? FamoColors.primary : null,
                  ),
                  child: Text(
                    '${day.day}',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                      color: numberColor,
                    ),
                  ),
                ),
              ),
              for (final e in events.take(shown))
                _pill(
                  e.title,
                  membersById[e.ownerId]!.color.tint,
                  membersById[e.ownerId]!.color.text,
                ),
              if (events.length > shown)
                _pill(
                  '+${events.length - shown}개',
                  FamoColors.divider,
                  FamoColors.moreText,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(String text, Color background, Color foreground) {
    return Container(
      height: 15,
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.clip,
        style: TextStyle(
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
