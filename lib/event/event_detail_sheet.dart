import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';
import 'reminder_field.dart';
import 'sheet.dart';

enum EventAction {
  edit,
  delete,
  send,
  confirm,
  decline,
  requestConfirm,

  /// 답이 없는 가족에게 다시 알린다.
  remind,
}

/// 일정 상세를 연다. 아래 버튼을 누르면 창을 닫고 그 동작을 돌려준다.
/// 공유 대상과 알림은 누르는 즉시 [onChanged], [onReminder]로 알린다.
Future<EventAction?> showEventDetailSheet(
  BuildContext context, {
  required CalendarEvent event,
  required String myId,
  required List<Member> members,
  required ValueChanged<CalendarEvent> onChanged,
  ValueChanged<int?>? onReminder,
}) => showFamoSheet(
  context,
  (_) => EventDetailSheet(
    event: event,
    myId: myId,
    members: members,
    onChanged: onChanged,
    onReminder: onReminder,
  ),
);

class EventDetailSheet extends StatefulWidget {
  const EventDetailSheet({
    super.key,
    required this.event,
    required this.myId,
    required this.members,
    required this.onChanged,
    this.onReminder,
  });

  final CalendarEvent event;
  final String myId;
  final List<Member> members;
  final ValueChanged<CalendarEvent> onChanged;

  /// 알림을 쓸 수 없으면 null.
  final ValueChanged<int?>? onReminder;

  @override
  State<EventDetailSheet> createState() => _EventDetailSheetState();
}

class _EventDetailSheetState extends State<EventDetailSheet> {
  late CalendarEvent _event = widget.event;

  void _toggleShare(String id) {
    final shared = _event.sharedWith;
    setState(
      () => _event = _event.copyWith(
        sharedWith: shared.contains(id)
            ? shared.difference({id})
            : {...shared, id},
      ),
    );
    widget.onChanged(_event);
  }

  Future<void> _confirmDelete() async {
    final names = aliasesOf(widget.members, _event.sharedWith);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('일정을 삭제할까요?'),
        content: Text(
          names.isEmpty
              ? '삭제하면 되돌릴 수 없어요.'
              : '$names에게도 더 이상 보이지 않아요. 삭제하면 되돌릴 수 없어요.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: FamoColors.deleteText),
            child: const Text('삭제하기'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.pop(context, EventAction.delete);
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.members.firstWhere((m) => m.id == _event.ownerId);
    // 삭제와 공유 대상 변경은 만든 사람만 한다(HANDOFF 3번).
    // 휴대폰 달력에서 가져온 일정은 원본과 어긋나지 않게 아무도 고치지 않는다.
    final mine = _event.ownerId == widget.myId;
    final family = widget.members.where((m) => m.id != widget.myId).toList();

    return SheetBody(
      title: _event.title,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: owner.color.tint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _event.periodLabel,
                style: const TextStyle(
                  fontSize: 17,
                  height: 24 / 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${owner.alias}의 일정',
                style: const TextStyle(
                  fontSize: 14,
                  color: FamoColors.moreText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_event.place.isNotEmpty) ...[
          _Info(Icons.place_outlined, '장소', _event.place),
          const SizedBox(height: 12),
        ],
        if (_event.memo.isNotEmpty) ...[
          _Info(Icons.notes, '메모', _event.memo),
          const SizedBox(height: 16),
        ],
        // 내 휴대폰 달력에서 온 일정은 휴대폰 달력 앱이 이미 알린다.
        if (widget.onReminder case final onReminder?
            when !(mine && _event.imported)) ...[
          ReminderField(
            minutes: _event.reminder,
            allDay: _event.allDay,
            onChanged: (minutes) {
              setState(() => _event = _event.copyWith(reminder: () => minutes));
              onReminder(minutes);
            },
          ),
          const SizedBox(height: 16),
        ],
        if (mine && family.isNotEmpty) ...[
          SharePicker(
            family: family,
            selected: _event.sharedWith,
            onToggle: _toggleShare,
          ),
          if (_event.recurring) ...[
            const SizedBox(height: 4),
            const Text(
              '반복 일정이라 모든 회차에 함께 적용돼요.',
              style: TextStyle(fontSize: 13, color: FamoColors.subText),
            ),
          ],
          const SizedBox(height: 16),
        ],
        if (mine && _event.sharedWith.isNotEmpty) ...[
          _ConfirmStatus(
            event: _event,
            members: widget.members,
            onRequest: () => Navigator.pop(context, EventAction.requestConfirm),
            onRemind: () => Navigator.pop(context, EventAction.remind),
          ),
          const SizedBox(height: 16),
        ],
        if (!mine && _event.confirmRequested.contains(widget.myId)) ...[
          _AnswerButtons(
            event: _event,
            myId: widget.myId,
            from: owner.alias,
            onAnswer: (action) => Navigator.pop(context, action),
          ),
          const SizedBox(height: 16),
        ],
        if (_event.imported && mine) ...[
          const Text(
            '휴대폰 달력에서 가져온 일정이에요. 수정과 삭제는 휴대폰 달력에서 해 주세요.',
            style: TextStyle(fontSize: 13, color: FamoColors.subText),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            if (mine && !_event.imported) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _confirmDelete,
                  style: sheetButtonStyle.copyWith(
                    foregroundColor: const WidgetStatePropertyAll(
                      FamoColors.deleteText,
                    ),
                    side: const WidgetStatePropertyAll(
                      BorderSide(color: FamoColors.holiday),
                    ),
                  ),
                  child: const Text('삭제'),
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (!_event.imported) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, EventAction.edit),
                  style: sheetButtonStyle.copyWith(
                    side: const WidgetStatePropertyAll(
                      BorderSide(color: FamoColors.primary),
                    ),
                  ),
                  child: const Text('수정'),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, EventAction.send),
                style: sheetButtonStyle,
                child: const Text('글로 보내기'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 만든 사람에게 가족의 답을 보여주고, 아직 묻지 않은 가족에게 요청한다.
class _ConfirmStatus extends StatelessWidget {
  const _ConfirmStatus({
    required this.event,
    required this.members,
    required this.onRequest,
    required this.onRemind,
  });

  final CalendarEvent event;
  final List<Member> members;
  final VoidCallback onRequest;
  final VoidCallback onRemind;

  @override
  Widget build(BuildContext context) {
    final asked = members.where((m) => event.confirmRequested.contains(m.id));
    final notAsked = event.sharedWith.difference(event.confirmRequested);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final m in asked)
          if (event.confirmed.contains(m.id))
            _ConfirmLine(_confirmedIcon, '${m.alias} 확인했어요')
          else if (event.declined.contains(m.id))
            _ConfirmLine(_declinedIcon, '${m.alias} 못 간대요')
          else
            _ConfirmLine(_waitingIcon, '${m.alias} 아직 답이 없어요'),
        if (event.unanswered.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onRemind,
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('답이 없는 가족에게 다시 알리기'),
            ),
          ),
        if (notAsked.isNotEmpty)
          OutlinedButton.icon(
            onPressed: onRequest,
            style: sheetButtonStyle,
            icon: const Icon(Icons.how_to_reg_outlined),
            label: Text(
              asked.isEmpty
                  ? '확인 요청하기'
                  : '${aliasesOf(members, notAsked)}에게도 확인 요청하기',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        if (notAsked.isNotEmpty && event.recurring) ...[
          const SizedBox(height: 4),
          const Text(
            '확인 요청은 이 날짜에만 적용돼요.',
            style: TextStyle(fontSize: 13, color: FamoColors.subText),
          ),
        ],
      ],
    );
  }
}

/// 받은 사람이 답하거나, 이미 한 답을 바꾸는 버튼.
class _AnswerButtons extends StatelessWidget {
  const _AnswerButtons({
    required this.event,
    required this.myId,
    required this.from,
    required this.onAnswer,
  });

  final CalendarEvent event;
  final String myId;
  final String from;
  final ValueChanged<EventAction> onAnswer;

  @override
  Widget build(BuildContext context) {
    if (event.waitsFor(myId)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$from의 확인 요청이 있어요. 날짜와 시간을 보고 답해 주세요.',
            style: const TextStyle(fontSize: 15, color: FamoColors.moreText),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => onAnswer(EventAction.decline),
                  style: sheetButtonStyle,
                  child: const Text('못 가요'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () => onAnswer(EventAction.confirm),
                  style: sheetButtonStyle.copyWith(
                    backgroundColor: const WidgetStatePropertyAll(
                      FamoColors.accent,
                    ),
                    foregroundColor: const WidgetStatePropertyAll(
                      FamoColors.text,
                    ),
                  ),
                  icon: const Icon(Icons.check),
                  label: const Text('확인했어요'),
                ),
              ),
            ],
          ),
        ],
      );
    }
    final declined = event.declined.contains(myId);
    return Row(
      children: [
        Expanded(
          child: _ConfirmLine(
            declined ? _declinedIcon : _confirmedIcon,
            declined ? '못 간다고 답했어요' : '확인했다고 답했어요',
          ),
        ),
        TextButton(
          onPressed: () =>
              onAnswer(declined ? EventAction.confirm : EventAction.decline),
          child: Text(declined ? '확인했어요로 바꾸기' : '못 가요로 바꾸기'),
        ),
      ],
    );
  }
}

const _confirmedIcon = Icon(
  Icons.check_circle,
  size: 20,
  color: FamoColors.primary,
);
const _declinedIcon = Icon(
  Icons.cancel,
  size: 20,
  color: FamoColors.deleteText,
);
const _waitingIcon = Icon(Icons.schedule, size: 20, color: FamoColors.subText);

class _ConfirmLine extends StatelessWidget {
  const _ConfirmLine(this.icon, this.text);

  final Icon icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        icon,
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
      ],
    ),
  );
}

class _Info extends StatelessWidget {
  const _Info(this.icon, this.label, this.text);

  final IconData icon;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 22, color: FamoColors.subText, semanticLabel: label),
      const SizedBox(width: 10),
      Expanded(
        child: SelectableText(
          text,
          style: const TextStyle(fontSize: 16, height: 22 / 16),
        ),
      ),
    ],
  );
}
