import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'core/app_theme.dart';
import 'providers/audio_provider.dart';
import 'providers/quran_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/para_list_screen.dart';

void main() {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  _initializeApp();

  runApp(const QuranApp());
}

Future<void> _initializeApp() async {
  // Give the UI time to mount
  await Future.delayed(const Duration(milliseconds: 100));
  
  // Wait exactly 1.5 seconds so the splash screen is visible
  await Future.delayed(const Duration(milliseconds: 1500));
  FlutterNativeSplash.remove();
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => QuranProvider()),
        ChangeNotifierProvider(create: (_) => AudioProvider()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'Quran App',
            debugShowCheckedModeBanner: false,
            themeMode: settings.themeMode,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            home: const ParaListScreen(),
          );
        },
      ),
    );
  }
}
