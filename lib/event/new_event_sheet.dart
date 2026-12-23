import 'package:material_ui/material_ui.dart';

import '../dates.dart';
import '../models.dart';
import '../theme.dart';

/// 새 일정 창을 연다. 저장하면 일정을, 그냥 닫으면 null을 돌려준다.
Future<CalendarEvent?> showNewEventSheet(
  BuildContext context, {
  required DateTime date,
  required String myId,
  required List<Member> members,
}) {
  return showModalBottomSheet<CalendarEvent>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    barrierColor: FamoColors.barrier,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => NewEventSheet(
      date: date,
      myId: myId,
      family: members.where((m) => m.id != myId).toList(),
    ),
  );
}

class NewEventSheet extends StatefulWidget {
  const NewEventSheet({
    super.key,
    required this.date,
    required this.myId,
    required this.family,
  });

  final DateTime date;
  final String myId;

  /// 나를 뺀 가족.
  final List<Member> family;

  @override
  State<NewEventSheet> createState() => _NewEventSheetState();
}

class _NewEventSheetState extends State<NewEventSheet> {
  final _title = TextEditingController();
  late DateTime _date = dateOnly(widget.date);
  TimeOfDay _startTime = const TimeOfDay(hour: 18, minute: 0);

  /// 시작을 옮겨도 길이가 유지되도록 종료 시각 대신 길이를 들고 있는다.
  int _minutes = 60;
  bool _allDay = false;

  /// 기본은 나만 보기다(HANDOFF 3번).
  final _sharedWith = <String>{};

  DateTime get _start => _allDay
      ? _date
      : DateTime(
          _date.year,
          _date.month,
          _date.day,
          _startTime.hour,
          _startTime.minute,
        );
  DateTime get _end =>
      _allDay ? _date : _start.add(Duration(minutes: _minutes));

  @override
  void dispose() {
    _title.dispose();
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
    final picked = await _pickTime(TimeOfDay.fromDateTime(_end));
    if (picked == null || !mounted) return;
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
      CalendarEvent(
        id: 'local-${DateTime.now().microsecondsSinceEpoch}',
        ownerId: widget.myId,
        title: title.isEmpty ? '새 일정' : title,
        start: _start,
        end: _end,
        allDay: _allDay,
        sharedWith: Set.unmodifiable(_sharedWith),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final names = widget.family
        .where((m) => _sharedWith.contains(m.id))
        .map((m) => m.alias)
        .join(', ');

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        // 키보드가 올라오면 그만큼 밀어 올린다.
        26 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '새 일정',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: '닫기',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _Label('일정 이름'),
          TextField(
            controller: _title,
            textInputAction: TextInputAction.done,
            style: const TextStyle(fontSize: 17),
            decoration: InputDecoration(
              hintText: '예: 할머니 생신 식사',
              hintStyle: const TextStyle(color: FamoColors.outsideMonth),
              contentPadding: const EdgeInsets.all(14),
              enabledBorder: _border(FamoColors.fieldBorder, 1),
              focusedBorder: _border(FamoColors.primary, 2),
            ),
          ),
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
                    label: dateOnly(_end) == _date ? '종료 시간' : '종료 시간 (다음 날)',
                    value: timeText(_end),
                    icon: Icons.schedule,
                    onTap: _pickEnd,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          if (widget.family.isNotEmpty) ...[
            const _Label('함께 볼 가족'),
            _FamilyPicker(
              family: widget.family,
              selected: _sharedWith,
              onToggle: (id) => setState(() {
                if (!_sharedWith.remove(id)) _sharedWith.add(id);
              }),
            ),
            const SizedBox(height: 8),
            Text(
              names.isEmpty ? '아무도 고르지 않으면 나만 볼 수 있어요.' : '$names에게 보여요.',
              style: const TextStyle(fontSize: 13, color: FamoColors.subText),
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
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontFamily: famoFont,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(names.isEmpty ? '저장' : '저장하고 공유'),
          ),
        ],
      ),
    );
  }
}

OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(12),
  borderSide: BorderSide(color: color, width: width),
);

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: FamoColors.subText,
      ),
    ),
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
        _Label(label),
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

/// 한 줄에 세 명까지, 넘치면 다음 줄로 내린다.
class _FamilyPicker extends StatelessWidget {
  const _FamilyPicker({
    required this.family,
    required this.selected,
    required this.onToggle,
  });

  final List<Member> family;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = family.length.clamp(1, 3);
      final width = (constraints.maxWidth - 8 * (columns - 1)) / columns;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final m in family)
            SizedBox(width: width, child: _button(m, selected.contains(m.id))),
        ],
      );
    },
  );

  Widget _button(Member m, bool on) => Semantics(
    toggled: on,
    child: OutlinedButton(
      key: ValueKey('share-${m.id}'),
      onPressed: () => onToggle(m.id),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        side: BorderSide(color: m.color.solid, width: 2),
        backgroundColor: on ? m.color.solid : Colors.white,
        foregroundColor: on ? Colors.white : m.color.text,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: famoFont,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Text(m.alias, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
  );
}
