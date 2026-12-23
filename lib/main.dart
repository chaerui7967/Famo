import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'data/database.dart';
import 'data/event_store.dart';
import 'data/family_server.dart';
import 'data/phone_calendar.dart';
import 'data/supabase_family_server.dart';
import 'home/home_screen.dart';
import 'models.dart';
import 'notifications/device_notifications.dart';
import 'notifications/notifications.dart';
import 'theme.dart';

// 실행할 때 --dart-define-from-file로 넣는다(README 참고).
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppDatabase();
  final server = await _connect();
  runApp(
    FamoApp(
      store: store,
      phone: DevicePhoneCalendar(),
      server: server,
      notifications: await _openNotifications(),
      family: await loadFamily(store),
    ),
  );
}

/// 주소가 없거나 연결에 실패하면 null. 그래도 혼자 쓰는 기능은 된다.
Future<FamilyServer?> _connect() async {
  if (_supabaseUrl.isEmpty || _supabaseKey.isEmpty) return null;
  try {
    final supabase = await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabaseKey,
    );
    return SupabaseFamilyServer(supabase.client);
  } catch (error, stack) {
    debugPrint('서버 연결 준비 실패: $error\n$stack');
    return null;
  }
}

/// 준비하지 못하면 null. 알림만 빼고 쓴다.
Future<Notifications?> _openNotifications() async {
  try {
    return await DeviceNotifications.open();
  } catch (error, stack) {
    debugPrint('알림 준비 실패: $error\n$stack');
    return null;
  }
}

/// 저장해 둔 가족. 없거나 읽지 못하면 혼자 쓰는 상태로 시작한다.
Future<Family> loadFamily(EventStore store) async {
  try {
    return await store.loadFamily() ?? Family.solo;
  } catch (error, stack) {
    debugPrint('가족 읽기 실패: $error\n$stack');
    return Family.solo;
  }
}

class FamoApp extends StatelessWidget {
  const FamoApp({
    super.key,
    required this.store,
    required this.phone,
    this.server,
    this.notifications,
    this.family = Family.solo,
    this.today,
  });

  final EventStore store;
  final PhoneCalendar phone;
  final FamilyServer? server;
  final Notifications? notifications;
  final Family family;

  /// 테스트에서 날짜를 고정할 때만 넣는다.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'famo',
      debugShowCheckedModeBanner: false,
      theme: famoTheme(),
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HomeScreen(
        family: family,
        store: store,
        phone: phone,
        server: server,
        notifications: notifications,
        today: today,
      ),
    );
  }
}
