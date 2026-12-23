import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../dates.dart';
import '../models.dart';
import '../theme.dart';
import 'sheet.dart';

/// 새 일정 창을 연다. 저장하면 일정을, 그냥 닫으면 null을 돌려준다.
Future<CalendarEvent?> showNewEventSheet(
  BuildContext context, {
  required DateTime date,
  required String myId,
  required List<Member> members,
}) => showFamoSheet(
  context,
  (_) => EventFormSheet(
    draft: CalendarEvent(
      id: const Uuid().v4(),
      ownerId: myId,
      title: '',
      start: DateTime(date.year, date.month, date.day, 18),
      end: DateTime(date.year, date.month, date.day, 19),
    ),
    isNew: true,
    family: members.where((m) => m.id != myId).toList(),
  ),
);

/// 일정 수정 창을 연다. 공유 대상은 상세 화면에서 바꾼다.
Future<CalendarEvent?> showEditEventSheet(
  BuildContext context,
  CalendarEvent event,
) => showFamoSheet(context, (_) => EventFormSheet(draft: event, isNew: false));

class EventFormSheet extends StatefulWidget {
  const EventFormSheet({
    super.key,
    required this.draft,
    required this.isNew,
    this.family = const [],
  });

  final CalendarEvent draft;
  final bool isNew;

  /// 나를 뺀 가족. 새 일정에서만 고른다.
  final List<Member> family;

  @override
  State<EventFormSheet> createState() => _EventFormSheetState();
}

class _EventFormSheetState extends State<EventFormSheet> {
  late final _title = TextEditingController(text: widget.draft.title);
  late final _place = TextEditingController(text: widget.draft.place);
  late final _memo = TextEditingController(text: widget.draft.memo);
  late DateTime _date = dateOnly(widget.draft.start);
  late bool _allDay = widget.draft.allDay;

  late TimeOfDay _startTime = _allDay
      ? const TimeOfDay(hour: 18, minute: 0)
      : TimeOfDay.fromDateTime(widget.draft.start);

  /// 시작을 옮겨도 길이가 유지되도록 종료 시각 대신 길이를 들고 있는다.
  late int _minutes = _allDay
      ? 60
      : widget.draft.end.difference(widget.draft.start).inMinutes;

  /// 여러 날짜리 종일 일정의 길이. 이 창에서 바꾸지는 않고 유지만 한다.
  late final int _extraDays = _allDay
      ? widget.draft.end.difference(widget.draft.start).inDays
      : 0;

  /// 새 일정의 기본은 나만 보기다(HANDOFF 3번).
  late final Set<String> _sharedWith = {...widget.draft.sharedWith};

  DateTime get _start => _allDay
      ? _date
      : DateTime(
          _date.year,
          _date.month,
          _date.day,
          _startTime.hour,
          _startTime.minute,
        );
  DateTime get _end => _allDay
      ? DateTime(_date.year, _date.month, _date.day + _extraDays)
      : _start.add(Duration(minutes: _minutes));

  String get _endLabel {
    final endDay = dateOnly(_end);
    if (endDay == _date) return '종료 시간';
    return endDay == DateTime(_date.year, _date.month, _date.day + 1)
        ? '종료 시간 (다음 날)'
        : '종료 시간 (${endDay.month}월 ${endDay.day}일)';
  }

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _memo.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year - 10),
      lastDate: DateTime(_date.year + 10, 12, 31),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<TimeOfDay?> _pickTime(TimeOfDay initial) => showTimePicker(
    context: context,
    initialTime: initial,
    // 앱의 시각 표시와 같게 24시간제로 고른다.
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );

  Future<void> _pickStart() async {
    final picked = await _pickTime(_startTime);
    if (picked != null && mounted) setState(() => _startTime = picked);
  }

  Future<void> _pickEnd() async {
    final current = TimeOfDay.fromDateTime(_end);
    final picked = await _pickTime(current);
    if (picked == null || picked == current || !mounted) return;
    // 시작보다 이른 시각을 고르면 다음 날 끝나는 일정으로 본다.
    final diff =
        (picked.hour - _startTime.hour) * 60 +
        picked.minute -
        _startTime.minute;
    setState(() => _minutes = diff % Duration.minutesPerDay);
  }

  void _save() {
    final title = _title.text.trim();
    Navigator.pop(
      context,
      widget.draft.copyWith(
        title: title.isEmpty ? '새 일정' : title,
        start: _start,
        end: _end,
        allDay: _allDay,
        place: _place.text.trim(),
        memo: _memo.text.trim(),
        sharedWith: Set.unmodifiable(_sharedWith),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SheetBody(
      title: widget.isNew ? '새 일정' : '일정 수정',
      children: [
        _TextInput(label: '일정 이름', hint: '예: 할머니 생신 식사', controller: _title),
        const SizedBox(height: 14),
        _PickerField(
          label: '날짜',
          value: dayLabel(_date),
          icon: Icons.calendar_today_outlined,
          onTap: _pickDate,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('하루 종일', style: TextStyle(fontSize: 16)),
          value: _allDay,
          onChanged: (v) => setState(() => _allDay = v),
        ),
        if (!_allDay) ...[
          Row(
            children: [
              Expanded(
                child: _PickerField(
                  label: '시작 시간',
                  value: timeText(_start),
                  icon: Icons.schedule,
                  onTap: _pickStart,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PickerField(
                  label: _endLabel,
                  value: timeText(_end),
                  icon: Icons.schedule,
                  onTap: _pickEnd,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        _TextInput(label: '장소', hint: '예: 한정식집 2층', controller: _place),
        const SizedBox(height: 14),
        _TextInput(
          label: '메모',
          hint: '예: 케이크 찾아가기',
          controller: _memo,
          multiline: true,
        ),
        const SizedBox(height: 14),
        if (widget.isNew) ...[
          if (widget.family.isNotEmpty) ...[
            SharePicker(
              family: widget.family,
              selected: _sharedWith,
              onToggle: (id) => setState(() {
                if (!_sharedWith.remove(id)) _sharedWith.add(id);
              }),
            ),
            const SizedBox(height: 6),
          ],
          // TODO: 1단계 달력 연동을 만들면 켤 수 있게 한다.
          const CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('휴대폰 기본 달력에도 저장', style: TextStyle(fontSize: 16)),
            subtitle: Text('아직 준비 중이에요.', style: TextStyle(fontSize: 13)),
            value: false,
            onChanged: null,
          ),
        ],
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _save,
          style: sheetButtonStyle,
          child: Text(
            widget.isNew && _sharedWith.isNotEmpty ? '저장하고 공유' : '저장',
          ),
        ),
      ],
    );
  }
}

OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(12),
  borderSide: BorderSide(color: color, width: width),
);

class _TextInput extends StatelessWidget {
  const _TextInput({
    required this.label,
    required this.hint,
    required this.controller,
    this.multiline = false,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool multiline;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(child: SheetLabel(label)),
      Semantics(
        label: label,
        child: TextField(
          key: ValueKey('input-$label'),
          controller: controller,
          minLines: multiline ? 2 : 1,
          maxLines: multiline ? 5 : 1,
          textInputAction: multiline
              ? TextInputAction.newline
              : TextInputAction.done,
          style: const TextStyle(fontSize: 17),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: FamoColors.outsideMonth),
            contentPadding: const EdgeInsets.all(14),
            enabledBorder: _border(FamoColors.fieldBorder, 1),
            focusedBorder: _border(FamoColors.primary, 2),
          ),
        ),
      ),
    ],
  );
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$label, $value',
    excludeSemantics: true,
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetLabel(label),
        Material(
          color: Colors.white,
          shape: _border(FamoColors.fieldBorder, 1),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  Icon(icon, size: 20, color: FamoColors.subText),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
