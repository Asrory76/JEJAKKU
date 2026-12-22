import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'services/background_alert_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  BackgroundAlertService.loadSavedSettings();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'JEJAKKU - GPS Tracker',
      theme: AppTheme.lightTheme,
      home: const LoginPage(),
    );
  }
}
