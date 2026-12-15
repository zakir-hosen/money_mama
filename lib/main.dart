import 'package:flutter/material.dart';
import 'sembast_helper.dart';
import 'auto_backup.dart';
import 'home_widget_sync.dart';
import 'main_page.dart';
import 'theme_manager.dart';

// The chosen theme's key; changing it restyles the whole app.
final ValueNotifier<String> themeNotifier =
    ValueNotifier<String>(moneyMamaThemeKey);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize Sembast/Database here
  await SembastHelper.instance.init();
  // Home screen widget: open the add form from its "+" button, and bring its
  // numbers up to date (a new month may have started since the last run).
  HomeWidgetSync.listenForAddButton();
  HomeWidgetSync.schedule();
  // Daily backup to Download/Money Mama; runs alongside start-up.
  AutoBackup.runIfDue();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Coming back to the app may be in a new month or day: refresh the widget
  // and make the daily backup if it's due.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () {
      HomeWidgetSync.schedule();
      AutoBackup.runIfDue();
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _loadTheme();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _loadTheme() async {
    final themeName = await SembastHelper.instance.getSetting(
      'theme',
      defaultValue: moneyMamaThemeKey,
    );
    themeNotifier.value = themeName;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: themeNotifier,
      builder: (_, themeName, __) {
        // Define base themes (used as a fallback and for default Light/Dark settings)
        final ThemeData lightTheme = getThemeData(lightThemeKey);
        final ThemeData darkTheme = getThemeData(darkThemeKey);

        return MaterialApp(
          title: 'Money Mama',
          debugShowCheckedModeBanner: false,

          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode:
              ThemeMode.system, // Let the builder or system handle the mode
          // Use the builder to wrap the entire app with the custom theme.
          // This ensures all pages, routes, and overlays inherit the custom theme.
          builder: (BuildContext context, Widget? child) {
            final Brightness systemBrightness =
                WidgetsBinding.instance.platformDispatcher.platformBrightness;

            ThemeData resolvedTheme;

            // 1. Resolve to the System Theme (based on system brightness)
            if (themeName == systemThemeKey) {
              resolvedTheme =
                  systemBrightness == Brightness.dark ? darkTheme : lightTheme;
            }
            // 2. Resolve to the specific saved theme (e.g., 'dark_blue' theme data)
            else {
              resolvedTheme = getThemeData(themeName);
            }

            // Return a Theme widget that forces the resolved theme onto the entire app subtree
            return Theme(
              data: resolvedTheme,
              child:
                  child ?? const SizedBox.shrink(), // child will be MainPage()
            );
          },

          home: const MainPage(), // MainPage is now handled by the builder
        );
      },
    );
  }
}
