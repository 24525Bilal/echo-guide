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
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF121212),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF4FC3F7),
            secondary: Color(0xFF81C784),
            surface: Color(0xFF1E1E2E),
            error: Color(0xFFFF5252),
          ),
          textTheme: const TextTheme(
            headlineLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
            headlineMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white),
            bodyLarge: TextStyle(fontSize: 18, color: Colors.white),
            labelLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 60),
              textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        home: const ModeSelectionScreen(),
      ),
    );
  }
}
