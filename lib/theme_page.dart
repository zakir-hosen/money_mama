import 'package:flutter/material.dart';
import 'sembast_helper.dart';
import 'main.dart';
import 'theme_manager.dart';

class ThemePage extends StatelessWidget {
  const ThemePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Themes'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // BRAND THEME (default)
          _buildThemeCard(
            context,
            'Money Mama (default)',
            moneyMamaThemeKey,
            getThemeData(moneyMamaThemeKey).colorScheme.primary,
            getThemeData(moneyMamaThemeKey).colorScheme.onPrimary,
          ),

          // DARK THEMES (Sorted from darkest)
          _buildThemeCard(
            context,
            'AMOLED Dark',
            amoledThemeKey,
            getThemeData(amoledThemeKey).colorScheme.surface,
            getThemeData(amoledThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Charcoal Grey',
            charcoalGreyThemeKey,
            getThemeData(charcoalGreyThemeKey).colorScheme.surface,
            getThemeData(charcoalGreyThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Forest Night',
            forestNightThemeKey,
            getThemeData(forestNightThemeKey).colorScheme.surface,
            getThemeData(forestNightThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Crimson Night',
            crimsonNightThemeKey,
            getThemeData(crimsonNightThemeKey).colorScheme.surface,
            getThemeData(crimsonNightThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Deep Purple',
            deepPurpleThemeKey,
            getThemeData(deepPurpleThemeKey).colorScheme.surface,
            getThemeData(deepPurpleThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Midnight Blue',
            midnightBlueThemeKey,
            getThemeData(midnightBlueThemeKey).colorScheme.surface,
            getThemeData(midnightBlueThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Dark Green',
            darkGreenThemeKey,
            getThemeData(darkGreenThemeKey).colorScheme.surface,
            getThemeData(darkGreenThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Dark Blue',
            darkBlueThemeKey,
            getThemeData(darkBlueThemeKey).colorScheme.surface,
            getThemeData(darkBlueThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Dark Teal',
            darkTealThemeKey,
            getThemeData(darkTealThemeKey).colorScheme.surface,
            getThemeData(darkTealThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Dark Theme',
            darkThemeKey,
            getThemeData(darkThemeKey).colorScheme.surface,
            getThemeData(darkThemeKey).colorScheme.onSurface,
          ),

          // LIGHT THEMES (Sorted from darker-light to brighter)
          _buildThemeCard(
            context,
            'Coral Sunset',
            coralSunsetThemeKey,
            getThemeData(coralSunsetThemeKey).colorScheme.surface,
            getThemeData(coralSunsetThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Light Theme',
            lightThemeKey,
            getThemeData(lightThemeKey).colorScheme.surface,
            getThemeData(lightThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Tropical Breeze',
            tropicalBreezeThemeKey,
            getThemeData(tropicalBreezeThemeKey).colorScheme.surface,
            getThemeData(tropicalBreezeThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Aqua Theme',
            aquaThemeKey,
            getThemeData(aquaThemeKey).colorScheme.surface,
            getThemeData(aquaThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Ocean Blue',
            oceanThemeKey,
            getThemeData(oceanThemeKey).colorScheme.surface,
            getThemeData(oceanThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Light Yellow',
            lightYellowThemeKey,
            getThemeData(lightYellowThemeKey).colorScheme.surface,
            getThemeData(lightYellowThemeKey).colorScheme.onSurface,
          ),
          _buildThemeCard(
            context,
            'Sunny Yellow',
            sunnyYellowThemeKey,
            getThemeData(sunnyYellowThemeKey).colorScheme.surface,
            getThemeData(sunnyYellowThemeKey).colorScheme.onSurface,
          ),
        ],
      ),
    );
  }

  Widget _buildThemeCard(
    BuildContext context,
    String title,
    String themeKey,
    Color backgroundColor,
    Color textColor,
  ) {
    return Card(
      color: backgroundColor,
      child: ListTile(
        title: Text(
          title,
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          'A simple preview of this theme.',
          style: TextStyle(color: textColor.withAlpha((0.7 * 255).round())),
        ),
        trailing: ValueListenableBuilder<String>(
          valueListenable: themeNotifier,
          builder: (_, currentTheme, __) {
            return RadioGroup<String>(
              groupValue: currentTheme,
              onChanged: (String? value) {
                if (value != null) {
                  _saveTheme(value);
                }
              },
              // In the card's text colour; the theme's own colour can match
              // the card (purple on the purple Money Mama card).
              child: Radio<String>(
                value: themeKey,
                fillColor: WidgetStatePropertyAll(textColor),
              ),
            );
          },
        ),
        onTap: () {
          _saveTheme(themeKey);
        },
      ),
    );
  }

  Future<void> _saveTheme(String themeKey) async {
    await SembastHelper.instance.saveSetting('theme', themeKey);
    themeNotifier.value = themeKey;
  }
}
