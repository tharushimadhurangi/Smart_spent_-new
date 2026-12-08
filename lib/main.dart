import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'theme/app_theme.dart';

// Providers
import 'providers/transaction_provider.dart';
import 'providers/bill_provider.dart';
import 'providers/goal_provider.dart';

// Screens
import 'pages/onboarding/splash_screen.dart';
import 'screens/reports_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const SmartSpentApp());
}

class SmartSpentApp extends StatelessWidget {
  const SmartSpentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Income and Expenses Provider
        ChangeNotifierProvider(
          create: (_) => TransactionProvider(),
        ),

        // Bills Provider
        ChangeNotifierProvider(
          create: (_) => BillProvider(),
        ),

        // Savings Goals Provider
        ChangeNotifierProvider(
          create: (_) => GoalProvider(),
        ),
      ],
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: AppTheme.themeMode,
        builder: (context, currentMode, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'SmartSpent',

            // Light and Dark Themes
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: currentMode,

            // Initial Screen
            home: const SplashScreen(),

            // Application Routes
            routes: {
              '/reports': (context) => const ReportsScreen(),
            },
          );
        },
      ),
    );
  }
}
