import 'package:flutter/material.dart';
import 'expense_page.dart';
import 'income_page.dart';
import 'sembast_helper.dart';
import 'package:intl/intl.dart';
import 'package:currency_picker/currency_picker.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<Map<String, dynamic>> _expenses = [];
  List<Map<String, dynamic>> _incomes = [];
  List<Map<String, dynamic>> _categories = [];
  String _selectedCurrencySymbol = '৳';
  String _selectedCurrencyCode = 'BDT';

  int _selectedMonth = DateTime.now().month;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await _loadCurrency();
    await _loadExpenses();
    await _loadIncomes();
    await _loadCategories();
  }

  Future<void> _loadCurrency() async {
    final currencyCode =
    await SembastHelper.instance.getSettings('currencyCode', defaultValue: 'BDT');
    final currency = CurrencyService().findByCode(currencyCode);
    if (mounted && currency != null) {
      setState(() {
        _selectedCurrencyCode = currency.code;
        _selectedCurrencySymbol = currency.symbol;
      });
    }
  }

  Future<void> _loadExpenses() async {
    final records = await SembastHelper.instance.getExpenses();
    if (mounted) {
      setState(() {
        _expenses = records.map((e) => {'id': e.key, ...e.value}).toList();
      });
    }
  }

  Future<void> _loadIncomes() async {
    final records = await SembastHelper.instance.getIncomes();
    if (mounted) {
      setState(() {
        _incomes = records.map((e) => {'id': e.key, ...e.value}).toList();
      });
    }
  }

  Future<void> _loadCategories() async {
    final categoriesFromDb = await SembastHelper.instance.getCategories();
    if (mounted) {
      setState(() {
        _categories = categoriesFromDb;
      });
    }
  }

  List<Map<String, dynamic>> _getTopItems(List<Map<String, dynamic>> list,
      {required bool isExpense, int? month, int? year}) {
    final filtered = list.where((item) {
      final date = DateTime.parse(item['date']);
      if (month != null && date.month != month) return false;
      if (year != null && date.year != year) return false;
      return true;
    }).toList();
    filtered.sort((a, b) => (b['amount'] as num).compareTo(a['amount'] as num));
    return filtered.take(5).toList();
  }

  Widget _buildTopItemCard(Map<String, dynamic> item,
      {required bool isExpense, double? maxAmount}) {
    final String category = item['category'] ?? 'Unknown';
    final double amount = (item['amount'] as num).toDouble();
    final String currency = item['currency'] ?? _selectedCurrencyCode;
    final String currencySymbol =
        CurrencyService().findByCode(currency)?.symbol ?? _selectedCurrencySymbol;

    final progress = (maxAmount != null && maxAmount > 0) ? (amount / maxAmount) : 0.0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isExpense ? Colors.red.shade50 : Colors.green.shade50,
        border: Border.all(color: Colors.blue.shade100),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(category, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(
                '$currencySymbol${amount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isExpense ? Colors.red.shade700 : Colors.green.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.blue.shade50,
              valueColor: AlwaysStoppedAnimation<Color>(
                isExpense ? Colors.red.shade400 : Colors.green.shade400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyTopList() {
    final topExpenses =
    _getTopItems(_expenses, isExpense: true, month: _selectedMonth, year: DateTime.now().year);
    final topIncomes =
    _getTopItems(_incomes, isExpense: false, month: _selectedMonth, year: DateTime.now().year);

    final maxExpenseAmount = topExpenses.isNotEmpty
        ? topExpenses.map((e) => (e['amount'] as num).toDouble()).reduce((a, b) => a > b ? a : b)
        : 1.0;
    final maxIncomeAmount = topIncomes.isNotEmpty
        ? topIncomes.map((e) => (e['amount'] as num).toDouble()).reduce((a, b) => a > b ? a : b)
        : 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Top of ${DateFormat.MMMM().format(DateTime(DateTime.now().year, _selectedMonth))}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (_expenses.any((e) =>
              DateTime.parse(e['date']).month != _selectedMonth))
                DropdownButton<int>(
                  value: _selectedMonth,
                  items: List.generate(12, (i) => i + 1).map((m) {
                    return DropdownMenuItem(
                      value: m,
                      child: Text(DateFormat.MMMM().format(DateTime(DateTime.now().year, m))),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _selectedMonth = value);
                  },
                ),
            ],
          ),
        ),
        ...topExpenses.map((e) => _buildTopItemCard(e, isExpense: true, maxAmount: maxExpenseAmount)),
        ...topIncomes.map((e) => _buildTopItemCard(e, isExpense: false, maxAmount: maxIncomeAmount)),
      ],
    );
  }

  Widget _buildSummaryCard(String title, double value) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('$_selectedCurrencySymbol${value.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final monthlyExpense = _expenses
        .where((e) =>
    DateTime.parse(e['date']).month == _selectedMonth &&
        DateTime.parse(e['date']).year == now.year)
        .fold<double>(0, (prev, e) => prev + (e['amount'] as num).toDouble());

    final monthlyIncome = _incomes
        .where((e) =>
    DateTime.parse(e['date']).month == _selectedMonth &&
        DateTime.parse(e['date']).year == now.year)
        .fold<double>(0, (prev, e) => prev + (e['amount'] as num).toDouble());

    final monthlySave = monthlyIncome - monthlyExpense;

    final yearlyExpense = _expenses
        .where((e) => DateTime.parse(e['date']).year == now.year)
        .fold<double>(0, (prev, e) => prev + (e['amount'] as num).toDouble());

    final yearlyIncome = _incomes
        .where((e) => DateTime.parse(e['date']).year == now.year)
        .fold<double>(0, (prev, e) => prev + (e['amount'] as num).toDouble());

    final yearlySave = yearlyIncome - yearlyExpense;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        backgroundColor: Colors.blue.shade800,
      ),
      body: ListView(
        children: [
          _buildMonthlyTopList(),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Summary', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          _buildSummaryCard('Monthly Average Expense', monthlyExpense),
          _buildSummaryCard('Monthly Average Income', monthlyIncome),
          _buildSummaryCard('Monthly Average Save', monthlySave),
          _buildSummaryCard('Yearly Average Expense', yearlyExpense),
          _buildSummaryCard('Yearly Average Income', yearlyIncome),
          _buildSummaryCard('Yearly Average Save', yearlySave),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
