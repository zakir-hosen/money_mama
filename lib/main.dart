// main.dart
import 'package:flutter/material.dart';
import 'sembast_helper.dart';

import 'main_page.dart';

final ValueNotifier<ThemeMode> themeNotifier =
ValueNotifier<ThemeMode>(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SembastHelper.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final themeName = await SembastHelper.instance.getSetting(
      'theme',
      defaultValue: 'system',
    );
    if (themeName == 'light') {
      themeNotifier.value = ThemeMode.light;
    } else if (themeName == 'dark') {
      themeNotifier.value = ThemeMode.dark;
    } else {
      themeNotifier.value = ThemeMode.system;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, themeMode, __) {
        return MaterialApp(
          title: 'টাকা হিসাব',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            // Professional Light Theme with Navy Blue and Warm Gray
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF1E3A8A), // Deep Navy Blue
              onPrimary: Colors.white,
              secondary: Color(0xFF3B82F6), // Professional Blue
              onSecondary: Colors.white,
              surface: Color(0xFFFAFAFA), // Light Gray
              onSurface: Color(0xFF1F2937),
              error: Color(0xFFDC2626), // Professional Red
              onError: Colors.white,
            ),
            useMaterial3: true,
            primaryColor: const Color(0xFF1E3A8A),

            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              elevation: 0,
              titleTextStyle: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 20,
              ),
              iconTheme: IconThemeData(color: Colors.white),
            ),
            scaffoldBackgroundColor: const Color(0xFFF8FAFC),
            cardColor: Colors.white,
            dividerColor: const Color(0xFFE5E7EB),
            textTheme: const TextTheme(
              titleLarge: TextStyle(
                color: Color(0xFF1F2937),
                fontWeight: FontWeight.w600,
                fontSize: 22,
              ),
              titleMedium: TextStyle(
                color: Color(0xFF374151),
                fontWeight: FontWeight.w500,
                fontSize: 18,
              ),
              bodyLarge: TextStyle(
                color: Color(0xFF374151),
                fontSize: 16,
              ),
              bodyMedium: TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 14,
              ),
            ),
            progressIndicatorTheme: const ProgressIndicatorThemeData(
              linearTrackColor: Color(0xFFE5E7EB),
              color: Color(0xFF3B82F6),
            ),
            bottomNavigationBarTheme: const BottomNavigationBarThemeData(
              backgroundColor: Colors.white,
              selectedItemColor: Color(0xFF1E3A8A),
              unselectedItemColor: Color(0xFF9CA3AF),
              type: BottomNavigationBarType.fixed,
              elevation: 8,
            ),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              elevation: 6,
            ),
            iconTheme: const IconThemeData(
              color: Color(0xFF6B7280),
            ),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const Color(0xFF1E3A8A);
                }
                return const Color(0xFF9CA3AF);
              }),
              trackColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const Color(0xFF1E3A8A).withOpacity(0.3);
                }
                return const Color(0xFF9CA3AF).withOpacity(0.3);
              }),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          darkTheme: ThemeData(
            // Professional Dark Theme with Sophisticated Dark Colors
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF60A5FA), // Lighter Blue for dark theme
              onPrimary: Color(0xFF1F2937),
              secondary: Color(0xFF3B82F6),
              onSecondary: Colors.white,
              surface: Color(0xFF1F2937), // Dark Gray
              onSurface: Color(0xFFF9FAFB),
              error: Color(0xFFF87171), // Softer Red for dark theme
              onError: Color(0xFF1F2937),
            ),
            useMaterial3: true,
            primaryColor: const Color(0xFF60A5FA),

            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1F2937),
              foregroundColor: Colors.white,
              elevation: 0,
              titleTextStyle: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 20,
              ),
              iconTheme: IconThemeData(color: Colors.white),
            ),
            scaffoldBackgroundColor: const Color(0xFF111827),
            cardColor: const Color(0xFF1F2937),
            dividerColor: const Color(0xFF374151),
            textTheme: const TextTheme(
              titleLarge: TextStyle(
                color: Color(0xFFF9FAFB),
                fontWeight: FontWeight.w600,
                fontSize: 22,
              ),
              titleMedium: TextStyle(
                color: Color(0xFFF3F4F6),
                fontWeight: FontWeight.w500,
                fontSize: 18,
              ),
              bodyLarge: TextStyle(
                color: Color(0xFFE5E7EB),
                fontSize: 16,
              ),
              bodyMedium: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 14,
              ),
            ),
            progressIndicatorTheme: const ProgressIndicatorThemeData(
              linearTrackColor: Color(0xFF374151),
              color: Color(0xFF60A5FA),
            ),
            bottomNavigationBarTheme: const BottomNavigationBarThemeData(
              backgroundColor: Color(0xFF1F2937),
              selectedItemColor: Color(0xFF60A5FA),
              unselectedItemColor: Color(0xFF9CA3AF),
              type: BottomNavigationBarType.fixed,
              elevation: 8,
            ),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: Color(0xFF60A5FA),
              foregroundColor: Color(0xFF1F2937),
              elevation: 6,
            ),
            iconTheme: const IconThemeData(
              color: Color(0xFF9CA3AF),
            ),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const Color(0xFF60A5FA);
                }
                return const Color(0xFF6B7280);
              }),
              trackColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const Color(0xFF60A5FA).withOpacity(0.3);
                }
                return const Color(0xFF6B7280).withOpacity(0.3);
              }),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF60A5FA),
                foregroundColor: const Color(0xFF1F2937),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          themeMode: themeMode,
          home: const MainPage(),
        );
      },
    );
  }
}