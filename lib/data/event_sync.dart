import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

import '../models.dart';
import 'event_store.dart';
import 'family_server.dart';

/// 휴대폰에서 바뀌어 서버로 보낼 일정.
class EventChange {
  const EventChange({
    required this.event,
    required this.revision,
    this.contentChanged = true,
    this.sharesChanged = true,
    this.requestConfirmation = const {},
    this.answer,
    this.deleted = false,
    this.seriesId,
    this.occurrenceStart,
  });

  final CalendarEvent event;

  /// 보내는 사이에 또 바뀌었는지 알아보는 번호.
  final int revision;

  /// 둘을 나눠 보내야 공유만 바꿀 때 가족이 고친 내용을 덮어쓰지 않는다.
  final bool contentChanged;
  final bool sharesChanged;

  /// 새로 확인을 요청할 가족. 내 일정에만 있다.
  final Set<String> requestConfirmation;

  /// 받은 일정에 내가 새로 한 답. [event]의 날짜와 시각을 보고 답한 것이다.
  final EventAnswer? answer;
  final bool deleted;

  /// 가져온 반복 일정에만 있다.
  final String? seriesId;
  final DateTime? occurrenceStart;
}

enum EventAnswer { confirmed, declined }

enum ChangeStatus {
  saved,

  /// 서버에서 지워짐.
  removed,

  /// 만든 사람이 지웠거나 공유를 풀어 더는 고칠 수 없음.
  gone,

  /// 저장하지 못함. 다음에 다시 보낸다.
  failed,
}

class ServerEvent {
  const ServerEvent(this.event, {this.seriesId, this.occurrenceStart});

  final CalendarEvent event;
  final String? seriesId;
  final DateTime? occurrenceStart;
}

class SyncResult {
  const SyncResult({
    required this.myId,
    required this.statuses,
    required this.events,
  });

  /// 서버가 본 내 구성원 id.
  final String myId;

  /// 보낸 일정 id마다 어떻게 됐는지.
  final Map<String, ChangeStatus> statuses;

  /// 서버에서 내가 볼 수 있는 일정 전체.
  final List<ServerEvent> events;
}

/// 바뀐 일정을 서버로 보내고, 서버에 있는 일정과 휴대폰을 맞춘다.
class EventSync {
  EventSync({required this.store, required this.server});

  static const _batch = 200;

  final EventStore store;
  final FamilyServer server;

  Future<void>? _running;
  bool _again = false;

  /// 가족에게 아직 알리지 못한 변경이 있는지.
  bool _toNotify = false;

  /// 실패하면 예외를 던진다. 못 보낸 일정은 남아 있다가 다음에 다시 보낸다.
  /// 이미 도는 중이면 끝난 뒤 한 번 더 돌고 함께 끝난다.
  Future<void> run(String myId) {
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = _loop(myId).whenComplete(() => _running = null);
  }

  /// 돌고 있는 동기화가 끝날 때까지 기다린다. 실패해도 끝난 것으로 본다.
  Future<void> idle() async {
    try {
      await _running;
    } catch (_) {
      // 실패는 run을 부른 쪽이 다룬다.
    }
  }

  Future<void> _loop(String myId) async {
    do {
      _again = false;
      await _once(myId);
    } while (_again);
    if (_toNotify) unawaited(_notify());
  }

  /// 알림은 못 보내도 일정은 이미 저장됐으므로 실패로 치지 않고, 다음 동기화 때 다시 한다.
  Future<void> _notify() async {
    _toNotify = false;
    try {
      if (!await server.sendNotifications()) _toNotify = true;
    } catch (error) {
      debugPrint('가족 알림 실패: $error');
      _toNotify = true;
    }
  }

  Future<void> _once(String myId) async {
    final changes = await store.pendingChanges(myId);
    var failed = 0;
    var sent = 0;
    // 보낼 것이 없어도 한 번은 불러서 가족 일정을 받는다.
    do {
      final batch = changes.skip(sent).take(_batch).toList();
      sent += batch.length;
      final result = await server
          .syncEvents(batch)
          .timeout(const Duration(seconds: 30));
      // 다른 사람의 목록으로 맞추면 내 일정이 지워질 수 있다.
      if (result.myId != myId) throw StateError('로그인한 구성원이 다름');
      if (batch.isNotEmpty) _toNotify = true;
      await store.applySync(myId, batch, result);
      failed += result.statuses.values
          .where((s) => s == ChangeStatus.failed)
          .length;
    } while (sent < changes.length);
    if (failed > 0) throw StateError('저장하지 못한 일정 $failed개');
  }
}
