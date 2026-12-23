import 'package:material_ui/material_ui.dart';

import '../notifications/reminders.dart';
import 'sheet.dart';

/// 일정 시각 알림을 고르는 칸. 이 휴대폰에서만 울린다.
class ReminderField extends StatelessWidget {
  const ReminderField({
    super.key,
    required this.minutes,
    required this.allDay,
    required this.onChanged,
  });

  final int? minutes;
  final bool allDay;
  final ValueChanged<int?> onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showDialog<({int? minutes})>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('알림'),
        children: [
          for (final MapEntry(key: value, value: label) in reminderChoices(
            allDay: allDay,
          ).entries)
            ListTile(
              selected: value == minutes,
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(label, style: const TextStyle(fontSize: 16)),
              trailing: value == minutes ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, (minutes: value)),
            ),
        ],
      ),
    );
    if (picked != null && picked.minutes != minutes) onChanged(picked.minutes);
  }

  @override
  Widget build(BuildContext context) => PickerField(
    label: '알림',
    value: reminderLabel(minutes, allDay: allDay),
    icon: minutes == null
        ? Icons.notifications_none
        : Icons.notifications_active_outlined,
    onTap: () => _pick(context),
  );
}
