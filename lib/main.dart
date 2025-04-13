import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/theme_provider.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'services/period_tracker_provider.dart';
import 'services/notification_service.dart';
import 'dart:io';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await NotificationService().init();

  if (Platform.isIOS) {
    await NotificationService().requestIOSPermissions();
  } else if (Platform.isAndroid) {
    await NotificationService().requestAndroidPermissions();
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => PeriodTrackerProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'HeyCortico',
          debugShowCheckedModeBanner: false,
          theme: themeProvider.isPeriodTrackerSection
              ? AppTheme.periodTrackerTheme
              : AppTheme.lightTheme,
          home: const HomeScreen(),
        );
      },
    );
  }
}
