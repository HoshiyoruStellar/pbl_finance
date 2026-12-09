import 'package:flutter/material.dart';

import 'ui/login.dart';
import 'utils/app_colors.dart';

void main() {
  runApp(const PblFinanceApp());
}

class PblFinanceApp extends StatelessWidget {
  const PblFinanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DompetAI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: const ColorScheme.light(
          primary: AppColors.cyan,
          onPrimary: AppColors.onCyan,
          primaryContainer: AppColors.cyanLight,
          onPrimaryContainer: AppColors.onCyan,
          secondary: AppColors.cyanBright,
          onSecondary: AppColors.onCyan,
          secondaryContainer: Color(0xFFB2EBF2),
          onSecondaryContainer: AppColors.onCyan,
          tertiary: AppColors.cyanBright,
          onTertiary: AppColors.onCyan,
          tertiaryContainer: AppColors.cyanLight,
          onTertiaryContainer: AppColors.onCyan,
          surface: Colors.white,
          onSurface: Color(0xFF111827),
          surfaceTint: Colors.transparent,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFE5E7EB),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE5E7EB), width: 1),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.cyan,
          foregroundColor: AppColors.onCyan,
          surfaceTintColor: Colors.transparent,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.cyan,
          foregroundColor: AppColors.onCyan,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.cyan,
            foregroundColor: AppColors.onCyan,
            surfaceTintColor: Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.cyan,
            foregroundColor: AppColors.onCyan,
            surfaceTintColor: Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: AppColors.onCyan),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.onCyan,
            side: const BorderSide(color: AppColors.cyan),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: AppColors.cyan, width: 2),
          ),
        ),
      ),
      home: const LoginPage(),
    );
  }
}
