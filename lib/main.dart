import 'package:flutter/material.dart';
import 'sembast_helper.dart';
import 'main_page.dart';
import 'theme_manager.dart'; // Import the new theme manager

final ValueNotifier<String> themeNotifier = ValueNotifier<String>(systemThemeKey);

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
      defaultValue: systemThemeKey,
    );
    themeNotifier.value = themeName;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: themeNotifier,
      builder: (_, themeName, __) {
        // Handle system theme separately.
        // You'll need to check the system's brightness.
        final Brightness systemBrightness =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;

        final ThemeData lightTheme = getThemeData(lightThemeKey);
        final ThemeData darkTheme = getThemeData(darkThemeKey);

        return MaterialApp(
          title: 'টাকা হিসাব',
          debugShowCheckedModeBanner: false,
          theme: lightTheme, // Default theme
          darkTheme: darkTheme, // Default dark theme
          themeMode: themeName == systemThemeKey
              ? ThemeMode.system
              : ThemeMode.light, // This can't be `ThemeMode.dark` if we have multiple dark themes

          // This is the correct way to handle multiple themes.
          // You can also use a custom builder.
          home: Theme(
            data: themeName == systemThemeKey
                ? (systemBrightness == Brightness.dark ? darkTheme : lightTheme)
                : getThemeData(themeName),
            child: const MainPage(),
          ),
        );
      },
    );
  }
}