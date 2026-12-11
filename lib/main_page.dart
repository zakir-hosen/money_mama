import 'package:flutter/material.dart';
import 'dashboard_page.dart';
import 'all_record.dart';
import 'settings_page.dart';
import 'plan_page.dart';
import 'home_widget_sync.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  /// The tab the app opens on (All Records).
  static const int _homeIndex = 1;
  int _selectedIndex = _homeIndex;

  static const List<Widget> _pages = <Widget>[
    DashboardPage(),
    AllRecordPage(),
    SettingsPage(),
    PlanPage(),
  ];

  @override
  void initState() {
    super.initState();
    addRecordRequested.addListener(_onAddRequested);
  }

  @override
  void dispose() {
    addRecordRequested.removeListener(_onAddRequested);
    super.dispose();
  }

  /// The widget's "+" button: close any open page or form and go to All
  /// Records, which opens the add form.
  void _onAddRequested() {
    if (!addRecordRequested.value) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _onItemTapped(_homeIndex);
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Back on any other tab returns to the starting tab instead of closing
    // the app; Back on the starting tab closes it as usual.
    return PopScope(
      canPop: _selectedIndex == _homeIndex,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onItemTapped(_homeIndex);
      },
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list),
            label: 'All Records',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.next_plan),
            label: 'Plan',
          ),
        ],
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        selectedItemColor:
            Theme.of(context).bottomNavigationBarTheme.selectedItemColor,
        unselectedItemColor:
            Theme.of(context).bottomNavigationBarTheme.unselectedItemColor,
        onTap: _onItemTapped,
      ),
    );
  }
}
