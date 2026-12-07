import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'theme/app_theme.dart';

import 'providers/transaction_provider.dart';
import 'providers/bill_provider.dart';
import 'providers/goal_provider.dart';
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
        ChangeNotifierProvider(
          create: (_) => GoalProvider(),
        ),
      ],
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: AppTheme.themeMode,
        builder: (context, currentMode, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'SmartSpend',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: currentMode,
            home: const SplashScreen(),
            routes: {
              '/reports': (context) => const ReportsScreen(),
            },
          );
        },
      ),
    );
  }
}
