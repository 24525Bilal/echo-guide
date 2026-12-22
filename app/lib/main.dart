import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/mode_selection_screen.dart';
import 'services/voice_service.dart';
import 'services/sensor_service.dart';
import 'services/navigation_service.dart';
import 'services/position_service.dart';
import 'services/map_service.dart';
import 'services/api_service.dart';
import 'services/offline_storage_service.dart';
import 'services/sensor_fusion_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EchoGuideApp());
}

class EchoGuideApp extends StatelessWidget {
  const EchoGuideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => VoiceService()),
        ChangeNotifierProvider(create: (_) => SensorService()),
        ChangeNotifierProvider(create: (_) => PositionService()),
        ChangeNotifierProvider(create: (_) => NavigationService()),
        ChangeNotifierProvider(create: (_) => MapService()),
        ChangeNotifierProvider(create: (_) => OfflineStorageService()),
        ChangeNotifierProvider(create: (_) => SensorFusionService()),
        Provider(create: (_) => ApiService()),
      ],
      child: MaterialApp(
        title: 'Echo Guide',
        debugShowCheckedModeBanner: false,
        theme: guideTheme(),
        home: const ModeSelectionScreen(),
      ),
    );
  }
}

ThemeData guideTheme() {
  const teal = Color(0xff00675d);
  const ink = Color(0xff102f30);
  const paper = Color(0xfff6f8f7);
  final scheme = ColorScheme.fromSeed(
      seedColor: teal,
      primary: teal,
      onSurface: ink,
      surface: Colors.white,
      primaryContainer: const Color(0xffcbede3));
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xff91a8a3)));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: paper,
    appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: paper,
        foregroundColor: ink,
        scrolledUnderElevation: 0,
        titleTextStyle:
            TextStyle(color: ink, fontSize: 21, fontWeight: FontWeight.w700)),
    dividerColor: const Color(0xffd6e1de),
    cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape:
            shape.copyWith(side: const BorderSide(color: Color(0xffd6e1de)))),
    textTheme: const TextTheme(
        headlineMedium: TextStyle(
            fontSize: 27,
            height: 1.2,
            fontWeight: FontWeight.bold,
            letterSpacing: -.6),
        headlineSmall: TextStyle(
            fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: -.5),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        bodyMedium:
            TextStyle(fontSize: 16, height: 1.4, color: Color(0xff425e5b))),
    listTileTheme: const ListTileThemeData(
        iconColor: teal,
        titleTextStyle:
            TextStyle(color: ink, fontSize: 17, fontWeight: FontWeight.w600),
        subtitleTextStyle: TextStyle(color: Color(0xff496360), fontSize: 15)),
    inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        enabledBorder: border,
        border: border),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            shape: shape,
            minimumSize: const Size(64, 56),
            textStyle:
                const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
    elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
            shape: shape,
            backgroundColor: teal,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size(64, 54))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            shape: shape, minimumSize: const Size(64, 50))),
  );
}
