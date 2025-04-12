import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'services/theme_provider.dart';
import 'services/period_tracker_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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
          title: 'Medical Diagnosis App',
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
