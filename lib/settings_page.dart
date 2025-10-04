import 'package:flutter/material.dart';
import 'package:currency_picker/currency_picker.dart';
import 'sembast_helper.dart';
import 'category_page.dart';
import 'theme_page.dart';
import 'backup_restore_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _selectedCurrencyCode = 'BDT';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final currencyCode = await SembastHelper.instance.getSetting(
      'currency',
      defaultValue: 'BDT',
    );
    setState(() {
      _selectedCurrencyCode = currencyCode;
    });
  }

  void _onCurrencyChanged(String currencyCode) async {
    setState(() {
      _selectedCurrencyCode = currencyCode;
    });
    await SembastHelper.instance.saveSetting('currency', currencyCode);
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
                child: Text(_selectedCurrencyCode),
              ),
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