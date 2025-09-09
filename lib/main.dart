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
            // Use colorScheme for modern theming
            colorScheme: ColorScheme.fromSwatch(
              primarySwatch: Colors.teal,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
            primaryColor: Colors.teal,

            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              elevation: 0,
            ),
            scaffoldBackgroundColor: Colors.white,
            cardColor: Colors.teal[50],
            dividerColor: Colors.teal[100],
            textTheme: TextTheme(
              titleLarge: TextStyle(color: Colors.teal[800], fontWeight: FontWeight.bold),
              titleMedium: TextStyle(color: Colors.teal[800], fontWeight: FontWeight.bold),
              bodyLarge: TextStyle(color: Colors.teal[800]),
              bodyMedium: TextStyle(color: Colors.grey[600]),
            ),
            progressIndicatorTheme: ProgressIndicatorThemeData(
              linearTrackColor: Colors.teal.shade50,
            ),
            bottomNavigationBarTheme: BottomNavigationBarThemeData(
              selectedItemColor: Colors.teal,
              unselectedItemColor: Colors.grey[600],
            ),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
            ),
            iconTheme: const IconThemeData(
              color: Colors.teal,
            ),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.teal;
                }
                return Colors.grey;
              }),
              trackColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.teal.withOpacity(0.5);
                }
                return Colors.grey.withOpacity(0.5);
              }),
            ),
          ),
          darkTheme: ThemeData(
            // Use colorScheme for modern theming
            colorScheme: ColorScheme.fromSwatch(
              primarySwatch: Colors.teal,
              brightness: Brightness.dark,
              accentColor: Colors.tealAccent,
            ),
            useMaterial3: true,
            primaryColor: Colors.tealAccent,

            appBarTheme: AppBarTheme(
              backgroundColor: Colors.grey[900],
              elevation: 0,
              titleTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              iconTheme: const IconThemeData(color: Colors.white),
            ),
            scaffoldBackgroundColor: Colors.grey[900],
            cardColor: Colors.grey[800],
            dividerColor: Colors.grey[700],
            textTheme: const TextTheme(
              titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              titleMedium: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              bodyLarge: TextStyle(color: Colors.white),
              bodyMedium: TextStyle(color: Colors.grey),
            ),
            progressIndicatorTheme: ProgressIndicatorThemeData(
              linearTrackColor: Colors.grey.shade700,
            ),
            bottomNavigationBarTheme: const BottomNavigationBarThemeData(
              selectedItemColor: Colors.tealAccent,
              unselectedItemColor: Colors.grey,
            ),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: Colors.tealAccent,
              foregroundColor: Colors.black,
            ),
            iconTheme: const IconThemeData(
              color: Colors.white,
            ),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.tealAccent;
                }
                return Colors.grey;
              }),
              trackColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.tealAccent.withOpacity(0.5);
                }
                return Colors.grey.withOpacity(0.5);
              }),
            ),
          ),
          themeMode: themeMode,
          home: const MainPage(),
        );
      },
    );
  }
}