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
  const SheetBody({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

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
                onPressed: () => Navigator.pop(context),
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
