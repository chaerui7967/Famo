import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.month,
    required this.members,
    required this.shownMemberIds,
    required this.allOn,
    required this.onMoveMonth,
    required this.onPickMonth,
    required this.onToggleMember,
    required this.onToggleAll,
    required this.onImport,
    required this.isSolo,
    required this.onFamily,
  });

  final DateTime month;
  final List<Member> members;
  final Set<String> shownMemberIds;
  final bool allOn;
  final ValueChanged<int> onMoveMonth;
  final VoidCallback onPickMonth;
  final ValueChanged<String> onToggleMember;
  final VoidCallback onToggleAll;
  final VoidCallback onImport;

  /// 아직 가족이 없으면 `가족 일정` 자리에 `가족 추가`를 둔다.
  final bool isSolo;

  /// 가족 추가 또는 가족 관리를 연다.
  final VoidCallback onFamily;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: FamoColors.primary,
        textStyle: DefaultTextStyle.of(context).style
            .copyWith(color: Colors.white),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 10, 16, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    const SizedBox(width: 12),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Tooltip(
                          message: '달 고르기',
                          child: InkWell(
                            onTap: onPickMonth,
                            borderRadius: BorderRadius.circular(14),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              // 좁은 화면이나 큰 글자에서는 연도가 잘리지 않게 줄인다.
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text.rich(
                                      TextSpan(
                                        text: '${month.month}월',
                                        style: const TextStyle(
                                          fontSize: 32,
                                          height: 44 / 32,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: '  ${month.year}년',
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w400,
                                              color: FamoColors.headerSubText,
                                            ),
                                          ),
                                        ],
                                      ),
                                      maxLines: 1,
                                    ),
                                    const Icon(
                                      Icons.arrow_drop_down,
                                      size: 26,
                                      color: Colors.white,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _iconButton(
                      Icons.chevron_left,
                      '이전 달',
                      () => onMoveMonth(-1),
                    ),
                    _iconButton(
                      Icons.chevron_right,
                      '다음 달',
                      () => onMoveMonth(1),
                    ),
                    if (!isSolo) ...[
                      _iconButton(
                        Icons.group_outlined,
                        '가족 관리',
                        onFamily,
                        filled: true,
                      ),
                      const SizedBox(width: 6),
                    ],
                    _iconButton(
                      Icons.install_mobile,
                      '휴대폰 달력 가져오기',
                      onImport,
                      filled: true,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    // 10명까지 가로로 밀어서 본다.
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(left: 16),
                        child: Row(
                          children: [
                            for (final m in members)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: _MemberButton(
                                  member: m,
                                  on: shownMemberIds.contains(m.id),
                                  onTap: () => onToggleMember(m.id),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      toggled: isSolo ? null : allOn,
                      child: OutlinedButton(
                        onPressed: isSolo ? onFamily : onToggleAll,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          side: const BorderSide(color: Colors.white, width: 2),
                          backgroundColor: allOn && !isSolo
                              ? Colors.white
                              : Colors.transparent,
                          foregroundColor: allOn && !isSolo
                              ? memberColors[0].text
                              : Colors.white,
                          textStyle: const TextStyle(
                            fontFamily: famoFont,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: Text(isSolo ? '가족 추가' : '가족 일정'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconButton(
    IconData icon,
    String tooltip,
    VoidCallback onPressed, {
    bool filled = false,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: filled ? 22 : 28),
      style: IconButton.styleFrom(
        fixedSize: Size(filled ? 44 : 40, 44),
        minimumSize: Size.zero,
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: Colors.white,
        backgroundColor: filled ? FamoColors.headerButton : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _MemberButton extends StatelessWidget {
  const _MemberButton({
    required this.member,
    required this.on,
    required this.onTap,
  });

  final Member member;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: on,
      label: member.alias,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 54,
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on ? member.color.tint : FamoColors.headerButton,
                  border: Border.all(
                    color: on ? FamoColors.accent : FamoColors.headerButton,
                    width: 3,
                  ),
                ),
                child: Text(
                  member.initial,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: on ? member.color.text : Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                member.alias,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: on ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
