import 'package:flutter/material.dart';

// Define your theme keys
const String lightThemeKey = 'light';
const String darkThemeKey = 'dark';
const String amoledThemeKey = 'amoled';
const String oceanThemeKey = 'ocean';
const String aquaThemeKey = 'aqua';
const String darkGreenThemeKey = 'darkGreen';
const String lightYellowThemeKey = 'lightYellow';
const String darkBlueThemeKey = 'darkBlue';
const String darkPurpleThemeKey = 'darkPurple';
const String darkTealThemeKey = 'darkTeal';
const String sunnyYellowThemeKey = 'sunny_yellow';
const String tropicalBreezeThemeKey = 'tropical_breeze';
const String coralSunsetThemeKey = 'coral_sunset';
const String midnightBlueThemeKey = 'midnightBlue';
const String forestNightThemeKey = 'forestNight';
const String crimsonNightThemeKey = 'crimsonNight';
const String deepPurpleThemeKey = 'deepPurple';
const String charcoalGreyThemeKey = 'charcoalGrey';
const String moneyMamaThemeKey =
    'moneyMama'; // brand theme, matches the app icon
const String systemThemeKey = 'system';

ThemeData getThemeData(String themeKey) {
  switch (themeKey) {
    case moneyMamaThemeKey:
      return _buildMoneyMamaTheme();
    case lightThemeKey:
      return _buildLightTheme();
    case darkThemeKey:
      return _buildDarkTheme();
    case amoledThemeKey:
      return _buildAmoledTheme();
    case oceanThemeKey:
      return _buildOceanTheme();
    case aquaThemeKey: // This should be aquaThemeKey, not aquaThemeKey()
      return _buildAquaTheme();
    case darkGreenThemeKey:
      return _buildDarkGreenTheme();
    case lightYellowThemeKey:
      return _buildLightYellowTheme();
    case darkBlueThemeKey:
      return _buildDarkBlueTheme();
    case darkPurpleThemeKey:
      return _buildDarkPurpleTheme();
    case darkTealThemeKey:
      return _buildDarkTealTheme();
    case sunnyYellowThemeKey: // Add this
      return _buildSunnyYellowTheme();
    case tropicalBreezeThemeKey: // Add this
      return _buildTropicalBreezeTheme();
    case coralSunsetThemeKey: // Add this
      return _buildCoralSunsetTheme();
    case midnightBlueThemeKey:
      return _buildMidnightBlueTheme(); // You'll create this function
    case forestNightThemeKey:
      return _buildForestNightTheme(); // You'll create this function
    case crimsonNightThemeKey:
      return _buildCrimsonNightTheme(); // You'll create this function
    case deepPurpleThemeKey:
      return _buildDeepPurpleTheme(); // You'll create this function
    case charcoalGreyThemeKey:
      return _buildCharcoalGreyTheme();
    case systemThemeKey:
    default:
      return _buildMoneyMamaTheme(); // Unknown keys fall back to the brand theme
  }
}

// All your theme definitions go here.

// Brand colours, taken from the app icon.
const Color _mamaPurple = Color(0xFF5B3FC4);
const Color _mamaGreen = Color(0xFF2FBF71);
const Color _mamaLavender = Color(0xFFDDD6FA);
const Color _mamaInk = Color(0xFF1F1A3D);

ThemeData _buildMoneyMamaTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: _mamaPurple,
    brightness: Brightness.light,
  ).copyWith(
    primary: _mamaPurple,
    onPrimary: Colors.white,
    secondary: _mamaGreen,
    onSecondary: Colors.white,
    surface: const Color(0xFFF7F5FF),
    onSurface: _mamaInk,
    error: const Color(0xFFDC2626),
    onError: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    primaryColor: _mamaPurple,
    appBarTheme: const AppBarTheme(
      backgroundColor: _mamaPurple,
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFFF4F1FD),
    cardColor: Colors.white,
    dividerColor: _mamaLavender,
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: _mamaPurple,
      foregroundColor: Colors.white,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: _mamaPurple,
      unselectedItemColor: Color(0xFF8A84A8),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: _mamaGreen,
      linearTrackColor: _mamaLavender,
    ),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: _mamaInk,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      titleMedium: TextStyle(
        color: Color(0xFF3B3466),
        fontWeight: FontWeight.w500,
        fontSize: 18,
      ),
      bodyLarge: TextStyle(
        color: Color(0xFF3B3466),
        fontSize: 16,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFF6B6590),
        fontSize: 14,
      ),
    ),
  );
}

ThemeData _buildLightTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: Color(0xFF1E3A8A),
      onPrimary: Colors.white,
      secondary: Color(0xFF3B82F6),
      onSecondary: Colors.white,
      surface: Color(0xFFFAFAFA),
      onSurface: Color(0xFF1F2937),
      error: Color(0xFFDC2626),
      onError: Colors.white,
    ),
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
  );
}

ThemeData _buildDarkTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF60A5FA),
      onPrimary: Color(0xFF1F2937),
      secondary: Color(0xFF3B82F6),
      onSecondary: Colors.white,
      surface: Color(0xFF1F2937),
      onSurface: Color(0xFFF9FAFB),
      error: Color(0xFFF87171),
      onError: Color(0xFF1F2937),
    ),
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
  );
}

ThemeData _buildAmoledTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF60A5FA),
      onPrimary: Colors.white,
      secondary: Color(0xFF3B82F6),
      onSecondary: Colors.white,
      surface: Color(0xFF000000), // Pure Black
      onSurface: Colors.white,
      error: Color(0xFFF87171),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF000000),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFF000000), // Pure Black
    cardColor: const Color(0xFF121212), // Dark Gray for cards
    dividerColor: const Color(0xFF212121),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      titleMedium: TextStyle(
        color: Colors.white70,
        fontWeight: FontWeight.w500,
        fontSize: 18,
      ),
      bodyLarge: TextStyle(
        color: Colors.white,
        fontSize: 16,
      ),
      bodyMedium: TextStyle(
        color: Colors.white60,
        fontSize: 14,
      ),
    ),
  );
}

ThemeData _buildOceanTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: Color(0xFF0D47A1), // Deep Blue
      onPrimary: Colors.white,
      secondary: Color(0xFF1976D2), // Medium Blue
      onSecondary: Colors.white,
      surface: Color(0xFFE3F2FD), // Very Light Blue
      onSurface: Color(0xFF0D47A1),
      error: Color(0xFFDC2626),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0D47A1),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFFBBDEFB), // Light Blue
    cardColor: Colors.white,
    dividerColor: const Color(0xFF90CAF9),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Color(0xFF0D47A1),
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      titleMedium: TextStyle(
        color: Color(0xFF1565C0),
        fontWeight: FontWeight.w500,
        fontSize: 18,
      ),
      bodyLarge: TextStyle(
        color: Color(0xFF1976D2),
        fontSize: 16,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFF42A5F5),
        fontSize: 14,
      ),
    ),
  );
}

ThemeData _buildAquaTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      // Or .dark depending on your theme
      primary: Color(0xFF00BCD4), // Aqua primary color
      onPrimary: Colors.white,
      secondary: Color(0xFF00ACC1), // Lighter Aqua accent
      onSecondary: Colors.white,
      surface: Color(0xFFE0F7FA), // Very light blue/aqua background
      onSurface: Color(0xFF006064), // Dark Aqua text color
      error: Color(0xFFF44336),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF00BCD4),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFFE0F7FA),
    cardColor: Colors.white,
    dividerColor: const Color(0xFF80DEEA),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Color(0xFF006064),
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFF00838F),
        fontSize: 14,
      ),
      // Define other text styles as needed
    ),
    // ... other theme properties
  );
}

// New function to define your dark green theme
ThemeData _buildDarkGreenTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      // Or .light depending on your preference
      primary: Color(0xFF1B5E20), // Dark Green primary
      onPrimary: Colors.white,
      secondary: Color(0xFF388E3C), // A slightly lighter green for accent
      onSecondary: Colors.white,
      surface: Color(0xFF212121), // Dark background for dark themes
      onSurface: Colors.white,
      error: Color(0xFFB00020), // Standard error color
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1B5E20), // Dark Green AppBar
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor:
        const Color(0xFF184E21), // A slightly darker green background
    cardColor: const Color(0xFF276E30), // Darker green for cards
    dividerColor: const Color(0xFF388E3C),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      titleMedium: TextStyle(
        color: Colors.white70,
        fontWeight: FontWeight.w500,
        fontSize: 18,
      ),
      bodyLarge: TextStyle(
        color: Colors.white,
        fontSize: 16,
      ),
      bodyMedium: TextStyle(
        color: Colors.white60,
        fontSize: 14,
      ),
    ),
    // Define other theme properties as needed (e.g., floatingActionButtonTheme, etc.)
  );
}

ThemeData _buildLightYellowTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: Color(0xFFFBC02D), // A warm yellow for primary
      onPrimary: Colors.black87, // Dark text on primary
      secondary: Color(0xFFF9A825), // A slightly darker yellow for secondary
      onSecondary: Colors.black87,
      surface: Color(0xFFFFF9C4), // Very light yellow for surface
      onSurface: Colors.black87, // Dark text on surface
      error: Color(0xFFD32F2F), // Standard red for errors
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFFBC02D), // Yellow AppBar
      foregroundColor: Colors.black87, // Dark text on AppBar
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.black87,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.black87),
    ),
    scaffoldBackgroundColor: const Color(0xFFFFF9C4), // Light yellow background
    cardColor: Colors.white, // White cards for contrast
    dividerColor: const Color(0xFFF0EAD6), // Light yellow divider
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Color(0xFFF57F17), // Darker yellow for titles
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      titleMedium: TextStyle(
        color: Color(0xFFE65100), // Orange-yellow for medium titles
        fontWeight: FontWeight.w500,
        fontSize: 18,
      ),
      bodyLarge: TextStyle(
        color: Colors.black87,
        fontSize: 16,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFF757575), // Grey for secondary text
        fontSize: 14,
      ),
    ),
    // You can add other theme properties here, like:
    // progressIndicatorTheme: ProgressIndicatorThemeData(
    //   color: Color(0xFFFBC02D),
    //   linearTrackColor: Color(0xFFF0EAD6),
    // ),
    // floatingActionButtonTheme: FloatingActionButtonThemeData(
    //   backgroundColor: Color(0xFFFBC02D),
    //   foregroundColor: Colors.black87,
    // ),
  );
}

// Placeholder for your other dark themes
ThemeData _buildDarkBlueTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF1976D2), // Darker Blue
      onPrimary: Colors.white,
      secondary: Color(0xFF42A5F5), // Medium Blue accent
      onSecondary: Colors.white,
      surface: Color(0xFF0D47A1), // Very Dark Blue background
      onSurface: Colors.white,
      error: Color(0xFFE53935),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0D47A1),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFF1565C0), // Darker Blue
    cardColor: const Color(0xFF1565C0),
    dividerColor: const Color(0xFF1976D2),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Colors.white70,
        fontSize: 14,
      ),
      // Define other text styles as needed
    ),
    // ... other theme properties
  );
}

ThemeData _buildDarkPurpleTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF673AB7), // Dark Purple
      onPrimary: Colors.white,
      secondary: Color(0xFF9575CD), // Lighter Purple accent
      onSecondary: Colors.white,
      surface: Color(0xFF311B92), // Very Dark Purple background
      onSurface: Colors.white,
      error: Color(0xFFE53935),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF311B92),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFF512DA8), // Darker Purple
    cardColor: const Color(0xFF512DA8),
    dividerColor: const Color(0xFF673AB7),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Colors.white70,
        fontSize: 14,
      ),
      // Define other text styles as needed
    ),
    // ... other theme properties
  );
}

ThemeData _buildDarkTealTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF00796B), // Dark Teal
      onPrimary: Colors.white,
      secondary: Color(0xFF26A69A), // Lighter Teal accent
      onSecondary: Colors.white,
      surface: Color(0xFF004D40), // Very Dark Teal background
      onSurface: Colors.white,
      error: Color(0xFFE53935),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF004D40),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFF00695C), // Darker Teal
    cardColor: const Color(0xFF00695C),
    dividerColor: const Color(0xFF00796B),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Colors.white70,
        fontSize: 14,
      ),
      // Define other text styles as needed
    ),
    // ... other theme properties
  );
}

ThemeData _buildSunnyYellowTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: Color(0xFFFFC107), // Amber/Sunny Yellow
      onPrimary: Color(0xFF333333), // Dark text on yellow
      secondary: Color(0xFFFFE082), // Lighter yellow accent
      onSecondary: Color(0xFF333333),
      surface: Color(0xFFFFF8E1), // Very light yellow background
      onSurface: Color(0xFF333333),
      error: Color(0xFFD32F2F),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFFFC107),
      foregroundColor: Color(0xFF333333),
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Color(0xFF333333),
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Color(0xFF333333)),
    ),
    scaffoldBackgroundColor: const Color(0xFFFFF8E1),
    cardColor: Colors.white, // Or a slightly off-white
    dividerColor: const Color(0xFFFFE082),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Color(0xFF333333),
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFF555555),
        fontSize: 14,
      ),
    ),
  );
}

ThemeData _buildTropicalBreezeTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: Color(0xFF4CAF50), // Green, like palm leaves
      onPrimary: Colors.white,
      secondary: Color(0xFF81C784), // Lighter green
      onSecondary: Colors.white,
      surface: Color(0xFFE8F5E9), // Very light green background
      onSurface: Color(0xFF2E7D32), // Dark green text
      error: Color(0xFFD32F2F),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF4CAF50),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFFE8F5E9),
    cardColor: Colors.white,
    dividerColor: const Color(0xFFAED581),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Color(0xFF2E7D32),
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFF388E3C),
        fontSize: 14,
      ),
    ),
  );
}

ThemeData _buildCoralSunsetTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: Color(0xFFFF7043), // Coral Orange
      onPrimary: Colors.white,
      secondary: Color(0xFFFFAB91), // Lighter coral accent
      onSecondary: Colors.white,
      surface: Color(0xFFFFF3E0), // Very light peachy background
      onSurface: Color(0xFFBF360C), // Dark orange text
      error: Color(0xFFD32F2F),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFFF7043),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFFFFF3E0),
    cardColor: Colors.white,
    dividerColor: const Color(0xFFFFAB91),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Color(0xFFBF360C),
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFFE64A19),
        fontSize: 14,
      ),
    ),
  );
}

ThemeData _buildMidnightBlueTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF0D47A1),
      onPrimary: Colors.white,
      secondary: Color(0xFF1976D2),
      onSecondary: Colors.white,
      surface: Color(0xFF000000),
      onSurface: Colors.white,
      error: Color(0xFFF87171),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF000000),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFF000000),
    cardColor: const Color(0xFF121212),
    dividerColor: const Color(0xFF212121),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      titleMedium: TextStyle(
        color: Colors.white70,
        fontWeight: FontWeight.w500,
        fontSize: 18,
      ),
      bodyLarge: TextStyle(
        color: Colors.white,
        fontSize: 16,
      ),
      bodyMedium: TextStyle(
        color: Colors.white60,
        fontSize: 14,
      ),
    ),
  );
}

ThemeData _buildCrimsonNightTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF7F0000),
      onPrimary: Colors.white,
      secondary: Color(0xFFB71C1C),
      onSecondary: Colors.white,
      surface: Color(0xFF330000),
      onSurface: Colors.white,
      error: Color(0xFFF87171),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF7F0000),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFF330000),
    cardColor: const Color(0xFF7F0000),
    dividerColor: const Color(0xFFB71C1C),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFFEF9A9A),
        fontSize: 14,
      ),
    ),
  );
}

ThemeData _buildForestNightTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF1A4314),
      onPrimary: Colors.white,
      secondary: Color(0xFF388E3C),
      onSecondary: Colors.white,
      surface: Color(0xFF0D260A),
      onSurface: Colors.white,
      error: Color(0xFFE57373),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1A4314),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFF0D260A),
    cardColor: const Color(0xFF1A4314),
    dividerColor: const Color(0xFF2E7D32),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFF66BB6A),
        fontSize: 14,
      ),
    ),
  );
}

ThemeData _buildDeepPurpleTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF4A148C), // Deep Purple
      onPrimary: Colors.white,
      secondary: Color(0xFF7B1FA2), // Lighter Purple accent
      onSecondary: Colors.white,
      surface: Color(0xFF210033), // Very Dark Purple background
      onSurface: Colors.white,
      error: Color(0xFFEF9A9A), // Light Red for errors
      onError: Color(0xFF3F0022),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF4A148C),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFF210033),
    cardColor: const Color(0xFF4A148C), // Slightly lighter purple for cards
    dividerColor: const Color(0xFF7B1FA2),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFFCE93D8), // Light purple for body text
        fontSize: 14,
      ),
    ),
  );
}

ThemeData _buildCharcoalGreyTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF263238), // Dark Blue Grey
      onPrimary: Colors.white,
      secondary: Color(0xFF455A64), // Medium Blue Grey accent
      onSecondary: Colors.white,
      surface: Color(0xFF101518), // Very Dark Grey background
      onSurface: Colors.white,
      error: Color(0xFFE57373),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF263238),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    scaffoldBackgroundColor: const Color(0xFF101518),
    cardColor: const Color(0xFF263238), // Slightly lighter grey for cards
    dividerColor: const Color(0xFF455A64),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 22,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFF90A4AE), // Light blue grey for body text
        fontSize: 14,
      ),
    ),
  );
}
// add more theme here
