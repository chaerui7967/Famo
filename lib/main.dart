import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const FamoApp());
}

class FamoApp extends StatelessWidget {
  const FamoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'famo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2F3FC4),
          primary: const Color(0xFF2F3FC4),
        ),
      ),
      home: const Scaffold(body: Center(child: Text('famo 준비 중'))),
    );
  }
}
