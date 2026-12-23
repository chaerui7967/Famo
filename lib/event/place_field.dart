import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';
import 'sheet.dart';

typedef PlaceSearch = Future<List<Place>> Function(String query);

/// 장소 칸. 적는 동안 아래에 추천 장소를 보여준다.
///
/// 추천은 돕기만 한다. 고르지 않아도, 찾지 못해도 적은 글이 그대로 남는다.
class PlaceField extends StatefulWidget {
  const PlaceField({super.key, required this.controller, this.search});

  final TextEditingController controller;

  /// 없으면 추천 없이 적기만 한다.
  final PlaceSearch? search;

  @override
  State<PlaceField> createState() => _PlaceFieldState();
}

class _PlaceFieldState extends State<PlaceField> {
  static const _pause = Duration(milliseconds: 400);

  Timer? _timer;
  List<Place> _places = const [];
  bool _focused = false;

  /// 늦게 온 답이 새로 적은 글의 추천을 덮지 않게 한다.
  int _latest = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onChanged(String text) {
    _timer?.cancel();
    final turn = ++_latest;
    final query = text.trim();
    if (query.runes.length < 2) {
      _show(const []);
      return;
    }
    _timer = Timer(_pause, () => _find(query, turn));
  }

  Future<void> _find(String query, int turn) async {
    List<Place> places;
    try {
      places = await widget.search!(query);
    } catch (_) {
      // 인터넷이 없어도 직접 적으면 되므로 알리지 않는다. 이유는 서버 쪽 코드가 남긴다.
      places = const [];
    }
    if (mounted && turn == _latest) _show(places);
  }

  void _show(List<Place> places) {
    final appeared = _places.isEmpty && places.isNotEmpty;
    if (_places.isEmpty && places.isEmpty) return;
    setState(() => _places = places);
    if (!appeared || !_focused) return;
    // 추천이 키보드에 가리지 않게 장소 칸을 창 위쪽으로 올린다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  void _choose(Place place) {
    _timer?.cancel();
    _latest++;
    final text = place.text;
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() => _places = const []);
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (on) => setState(() => _focused = on),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTextField(
          label: '장소',
          hint: '예: 한정식집 2층',
          controller: widget.controller,
          maxLength: maxPlaceLength,
          onChanged: widget.search == null ? null : _onChanged,
        ),
        if (_focused && _places.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            // 추천을 누를 때 장소 칸에서 빠져나간 것으로 보지 않게 한다.
            child: TextFieldTapRegion(
              child: Material(
                color: Colors.white,
                shape: fieldBorder(FamoColors.fieldBorder, 1),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, place) in _places.indexed) ...[
                      if (i > 0)
                        const Divider(height: 1, color: FamoColors.fieldBorder),
                      _Suggestion(place, onTap: () => _choose(place)),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Suggestion extends StatelessWidget {
  const _Suggestion(this.place, {required this.onTap});

  final Place place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const Icon(
                Icons.place_outlined,
                size: 20,
                color: FamoColors.subText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      place.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (place.address.isNotEmpty)
                      Text(
                        place.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: FamoColors.subText,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
