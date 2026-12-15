import 'package:flutter/material.dart';
import 'package:currency_picker/currency_picker.dart';
import 'readable_color.dart';
import 'sembast_helper.dart';
import 'category_page.dart';
import 'theme_page.dart';
import 'backup_restore_page.dart';
import 'home_widget_sync.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _selectedCurrencyCode = 'BDT';
  bool _hideWidgetAmounts = false;
  bool _canAddWidget = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final currencyCode = await SembastHelper.instance.getCurrencyCode();
    final hideAmounts = await SembastHelper.instance
            .getSetting(widgetHideAmountsKey, defaultValue: false) ==
        true;
    final canAddWidget = await HomeWidgetSync.canAddToHomeScreen();
    if (!mounted) return;
    setState(() {
      _selectedCurrencyCode = currencyCode;
      _hideWidgetAmounts = hideAmounts;
      _canAddWidget = canAddWidget;
    });
  }

  Future<void> _onHideWidgetAmountsChanged(bool value) async {
    setState(() => _hideWidgetAmounts = value);
    await SembastHelper.instance.saveSetting(widgetHideAmountsKey, value);
  }

  void _onCurrencyChanged(String currencyCode) async {
    setState(() {
      _selectedCurrencyCode = currencyCode;
    });
    await SembastHelper.instance.saveCurrencyCode(currencyCode);
  }

  /// Some themes draw this button's text in their dark brand colour on a dark
  /// button, or pale yellow on a light one; keep the currency code readable.
  ButtonStyle _currencyButtonStyle(BuildContext context) {
    final theme = Theme.of(context);
    final themed = theme.elevatedButtonTheme.style;
    final background = themed?.backgroundColor?.resolve({}) ??
        theme.colorScheme.surfaceContainerLow;
    final foreground =
        themed?.foregroundColor?.resolve({}) ?? theme.colorScheme.primary;
    return ElevatedButton.styleFrom(
      foregroundColor: readableOn(foreground, background, minContrast: 4.5),
    );
  }

  void _navigateToCategoryPage() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const CategoryPage()),
    );
  }

  void _navigateToThemePage() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ThemePage()),
    );
  }

  void _navigateToBackupRestorePage() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const BackupRestorePage()),
    );
  }

  Future<void> _showCurrencyPicker() async {
    showCurrencyPicker(
      context: context,
      showFlag: true,
      showSearchField: true,
      showCurrencyName: true,
      showCurrencyCode: true,
      onSelect: (Currency currency) {
        _onCurrencyChanged(currency.code);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: <Widget>[
          Card(
            child: ListTile(
              title: const Text('Manage Categories'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: _navigateToCategoryPage,
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Change Theme'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: _navigateToThemePage,
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Currency'),
              trailing: ElevatedButton(
                onPressed: _showCurrencyPicker,
                style: _currencyButtonStyle(context),
                child: Text(_selectedCurrencyCode),
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Hide amounts on home screen widget'),
                  subtitle:
                      const Text('Show only how much of the budget is used'),
                  value: _hideWidgetAmounts,
                  onChanged: _onHideWidgetAmountsChanged,
                ),
                if (_canAddWidget)
                  const ListTile(
                    title: Text('Add widget to home screen'),
                    trailing: Icon(Icons.add_to_home_screen),
                    onTap: HomeWidgetSync.addToHomeScreen,
                  ),
              ],
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Backup & Restore'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: _navigateToBackupRestorePage,
            ),
          ),
        ],
      ),
    );
  }
}
