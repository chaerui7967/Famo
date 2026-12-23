import 'package:material_ui/material_ui.dart';

import '../event/sheet.dart';
import '../theme.dart';

/// 연도와 달을 고르는 창. 고른 달의 1일을, `오늘`을 누르면 오늘을 돌려준다.
Future<DateTime?> showMonthPicker(
  BuildContext context, {
  required DateTime month,
  required DateTime today,
}) =>
    showFamoSheet(context, (_) => MonthPickerSheet(month: month, today: today));

class MonthPickerSheet extends StatefulWidget {
  const MonthPickerSheet({super.key, required this.month, required this.today});

  final DateTime month;
  final DateTime today;

  @override
  State<MonthPickerSheet> createState() => _MonthPickerSheetState();
}

class _MonthPickerSheetState extends State<MonthPickerSheet> {
  late int _year = widget.month.year;

  @override
  Widget build(BuildContext context) => SheetBody(
    title: '달 고르기',
    children: [
      Row(
        children: [
          IconButton(
            tooltip: '이전 해',
            onPressed: () => setState(() => _year--),
            icon: const Icon(Icons.chevron_left, size: 28),
          ),
          Expanded(
            child: Text(
              '$_year년',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: '다음 해',
            onPressed: () => setState(() => _year++),
            icon: const Icon(Icons.chevron_right, size: 28),
          ),
        ],
      ),
      const SizedBox(height: 8),
      for (var row = 0; row < 4; row++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            spacing: 8,
            children: [
              for (var m = row * 3 + 1; m <= row * 3 + 3; m++)
                Expanded(child: _monthButton(m)),
            ],
          ),
        ),
      const SizedBox(height: 4),
      OutlinedButton(
        onPressed: () => Navigator.pop(context, widget.today),
        style: sheetButtonStyle,
        child: const Text('오늘로 가기'),
      ),
    ],
  );

  Widget _monthButton(int month) {
    final selected = _year == widget.month.year && month == widget.month.month;
    final isThisMonth =
        _year == widget.today.year && month == widget.today.month;
    return Semantics(
      selected: selected,
      child: TextButton(
        key: ValueKey('month-$month'),
        onPressed: () => Navigator.pop(context, DateTime(_year, month)),
        style: sheetButtonStyle.copyWith(
          backgroundColor: WidgetStatePropertyAll(
            selected ? FamoColors.primary : FamoColors.listBackground,
          ),
          foregroundColor: WidgetStatePropertyAll(
            selected ? Colors.white : FamoColors.text,
          ),
          // 이번 달은 노란 테두리로 알려준다.
          side: WidgetStatePropertyAll(
            isThisMonth
                ? const BorderSide(color: FamoColors.accent, width: 2)
                : BorderSide.none,
          ),
        ),
        child: Text('$month월'),
      ),
    );
  }
}
