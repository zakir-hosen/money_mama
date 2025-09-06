import 'package:flutter/material.dart';
import 'expense_page.dart';
import 'income_page.dart';
import 'dashboard_page.dart'; // <-- import the new page
import 'all_record.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 1;

  static const List<Widget> _pages = <Widget>[
    DashboardPage(),
    AllRecordPage(),
    ExpensePage(),
    IncomePage(), // <-- add the new page
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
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
            label: 'List',
          ),
          // BottomNavigationBarItem(
          //   icon: Icon(Icons.money_off),
          //   label: 'Expenses',
          // ),
          // BottomNavigationBarItem(
          //   icon: Icon(Icons.attach_money),
          //   label: 'Income',
          // ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blueAccent,
        onTap: _onItemTapped,
      ),
    );
  }
}
