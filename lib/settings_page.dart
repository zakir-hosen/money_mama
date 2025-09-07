// settings_page.dart
import 'package:flutter/material.dart';
import 'package:currency_picker/currency_picker.dart';
import 'sembast_helper.dart';
import 'main.dart';
import 'package:intl/intl.dart';
import 'category_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _isDarkMode = false;
  String _selectedCurrencyCode = 'BDT';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final themeMode = await SembastHelper.instance.getSetting(
      'theme',
      defaultValue: 'system',
    );
    final currencyCode = await SembastHelper.instance.getSetting(
      'currency',
      defaultValue: 'BDT',
    );
    setState(() {
      _isDarkMode = themeMode == 'dark';
      _selectedCurrencyCode = currencyCode;
    });
  }

  Future<void> _saveThemeMode(bool isDark) async {
    final themeName = isDark ? 'dark' : 'light';
    await SembastHelper.instance.saveSetting('theme', themeName);
    themeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;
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

  Future<void> _confirmDataReset() async {
    final bool? shouldReset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ডেটা রিসেট করুন?'),
        content: const Text('আপনি কি নিশ্চিত যে আপনি সমস্ত ডেটা মুছে ফেলতে চান? এই অ্যাকশনটি ফিরিয়ে আনা যাবে না।'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('বাতিল'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('রিসেট'),
          ),
        ],
      ),
    );

    if (shouldReset == true) {
      await SembastHelper.instance.clearAllData();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সমস্ত ডেটা রিসেট করা হয়েছে')),
      );
      // Reload settings to reflect the reset
      await _loadSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('সেটিংস'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: <Widget>[
          Card(
            child: ListTile(
              title: const Text('ডার্ক মোড'),
              trailing: Switch(
                value: _isDarkMode,
                onChanged: (value) {
                  setState(() {
                    _isDarkMode = value;
                  });
                  _saveThemeMode(value);
                },
              ),
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('কারেন্সি'),
              trailing: ElevatedButton(
                onPressed: _showCurrencyPicker,
                child: Text(_selectedCurrencyCode),
              ),
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('ক্যাটাগরি ম্যানেজ করুন'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: _navigateToCategoryPage,
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('ডাটা রিসেট করুন'),
              trailing: IconButton(
                icon: const Icon(Icons.delete_forever, color: Colors.red),
                onPressed: _confirmDataReset,
              ),
            ),
          ),
        ],
      ),
    );
  }
}