import 'package:flutter/material.dart';
import 'Screens/SplashScreen.dart';
import 'app_settings.dart';
import 'models/conversation_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize app settings
  await AppSettings().loadSettings();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettings(),
      builder: (context, child) {
        return MaterialApp(
          title: 'EchoSee Smart Glasses',
          theme: AppSettings().themeData,
          home: const OnboardingScreen(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
