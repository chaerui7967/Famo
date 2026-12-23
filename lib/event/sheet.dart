import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';

/// 아래에서 올라오는 창. 일정 화면들이 같이 쓴다.
Future<T?> showFamoSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: FamoColors.barrier,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: builder,
    );

class SheetBody extends StatelessWidget {
  const SheetBody({
    super.key,
    required this.title,
    required this.children,
    this.onClose,
  });

  final String title;
  final List<Widget> children;

  /// 닫기 버튼. 정하지 않으면 뒤로 가기와 같다.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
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
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: '닫기',
                onPressed: onClose ?? () => Navigator.maybePop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class SheetLabel extends StatelessWidget {
  const SheetLabel(this.text, {super.key});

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

class SheetText extends StatelessWidget {
  const SheetText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 15,
      height: 22 / 15,
      color: FamoColors.moreText,
    ),
  );
}

OutlineInputBorder fieldBorder(Color color, double width) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(12),
  borderSide: BorderSide(color: color, width: width),
);

class SheetTextField extends StatelessWidget {
  const SheetTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.multiline = false,
    this.maxLength,
    this.code = false,
    this.onChanged,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool multiline;
  final int? maxLength;

  /// 초대 코드처럼 대문자로 적는 칸.
  final bool code;
  final ValueChanged<String>? onChanged;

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
          onChanged: onChanged,
          minLines: multiline ? 2 : 1,
          maxLines: multiline ? 5 : 1,
          textInputAction: multiline
              ? TextInputAction.newline
              : TextInputAction.done,
          autocorrect: !code,
          enableSuggestions: !code,
          textCapitalization: code
              ? TextCapitalization.characters
              : TextCapitalization.none,
          inputFormatters: [
            if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
          ],
          style: const TextStyle(fontSize: 17),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: FamoColors.outsideMonth),
            contentPadding: const EdgeInsets.all(14),
            enabledBorder: fieldBorder(FamoColors.fieldBorder, 1),
            focusedBorder: fieldBorder(FamoColors.primary, 2),
          ),
        ),
      ),
    ],
  );
}

final sheetButtonStyle = ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(0, 54)),
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
  textStyle: const WidgetStatePropertyAll(
    TextStyle(fontFamily: famoFont, fontSize: 16, fontWeight: FontWeight.w700),
  ),
);

/// `함께 볼 가족`. 한 줄에 세 명까지, 넘치면 다음 줄로 내린다.
class SharePicker extends StatelessWidget {
  const SharePicker({
    super.key,
    required this.family,
    required this.selected,
    required this.onToggle,
  });

  /// 나를 뺀 가족.
  final List<Member> family;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final names = aliasesOf(family, selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetLabel('함께 볼 가족'),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = family.length.clamp(1, 3);
            final width = (constraints.maxWidth - 8 * (columns - 1)) / columns;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in family)
                  SizedBox(
                    width: width,
                    child: _button(m, selected.contains(m.id)),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          names.isEmpty ? '아무도 고르지 않으면 나만 볼 수 있어요.' : '$names에게 보여요.',
          style: const TextStyle(fontSize: 13, color: FamoColors.subText),
        ),
      ],
    );
  }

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

/// 누르면 고르는 창이 열리는 칸.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  /// 고르는 창을 닫은 뒤 키보드가 다시 올라와 아래 버튼을 가리지 않게 한다.
  void _tap() {
    FocusManager.instance.primaryFocus?.unfocus();
    onTap();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$label, $value',
    excludeSemantics: true,
    onTap: _tap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetLabel(label),
        Material(
          color: Colors.white,
          shape: fieldBorder(FamoColors.fieldBorder, 1),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _tap,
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
