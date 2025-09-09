// dashboard_page.dart
import 'package:flutter/material.dart';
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
  }

  Future<void> _loadCurrency() async {
    final currencyCode =
    await SembastHelper.instance.getSetting('currencyCode', defaultValue: 'BDT');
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
    final theme = Theme.of(context);
    final String category = item['category'] ?? 'Unknown';
    final double amount = (item['amount'] as num).toDouble();
    final String currency = item['currency'] ?? _selectedCurrencyCode;
    final String currencySymbol =
        CurrencyService().findByCode(currency)?.symbol ?? _selectedCurrencySymbol;

    final progress = (maxAmount != null && maxAmount > 0) ? (amount / maxAmount) : 0.0;
    final isDarkMode = theme.brightness == Brightness.dark;

    final color = isExpense
        ? const Color(0xFFDC2626)  // Professional red
        : const Color(0xFF059669); // Professional green

    final backgroundColor = isExpense
        ? const Color(0xFFDC2626).withOpacity(0.1)
        : const Color(0xFF059669).withOpacity(0.1);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isExpense ? Icons.trending_down : Icons.trending_up,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      DateFormat('MMM dd').format(DateTime.parse(item['date'])),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$currencySymbol${amount.toStringAsFixed(2)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: theme.colorScheme.outline.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation<Color>(color),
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

    final hasAnyData = topExpenses.isNotEmpty || topIncomes.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Top of ${DateFormat.MMMM().format(DateTime(DateTime.now().year, _selectedMonth))}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_expenses.any((e) =>
              DateTime.parse(e['date']).month != _selectedMonth) ||
                  _incomes.any((e) =>
                  DateTime.parse(e['date']).month != _selectedMonth))
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                    ),
                  ),
                  child: DropdownButton<int>(
                    value: _selectedMonth,
                    underline: const SizedBox(),
                    items: List.generate(12, (i) => i + 1).map((m) {
                      return DropdownMenuItem(
                        value: m,
                        child: Text(
                          DateFormat.MMMM().format(DateTime(DateTime.now().year, m)),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _selectedMonth = value);
                    },
                  ),
                ),
            ],
          ),
        ),
        if (!hasAnyData)
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.analytics_outlined,
                  size: 48,
                  color: Theme.of(context).colorScheme.outline,
                ),
                const SizedBox(height: 12),
                Text(
                  'No data for this month',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                Text(
                  'Add some transactions to see insights',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
        if (topExpenses.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Top Expenses',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: const Color(0xFFDC2626),
              ),
            ),
          ),
          ...topExpenses.map((e) => _buildTopItemCard(e, isExpense: true, maxAmount: maxExpenseAmount)),
        ],
        if (topIncomes.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Top Incomes',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF059669),
              ),
            ),
          ),
          ...topIncomes.map((e) => _buildTopItemCard(e, isExpense: false, maxAmount: maxIncomeAmount)),
        ],
      ],
    );
  }

  Widget _buildSummaryCard(String title, double value, IconData icon, Color color) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_selectedCurrencySymbol${value.abs().toStringAsFixed(2)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: value >= 0 ? color : const Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
          ),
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
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: const Text('Dashboard'),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: RefreshIndicator(
        onRefresh: _loadInitialData,
        child: ListView(
          children: [
            _buildMonthlyTopList(),
            const SizedBox(height: 24),

            // Summary Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Summary',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // Monthly Summary
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                'This Month',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            _buildSummaryCard(
              'Income',
              monthlyIncome,
              Icons.trending_up,
              const Color(0xFF059669),
            ),
            _buildSummaryCard(
              'Expense',
              monthlyExpense,
              Icons.trending_down,
              const Color(0xFFDC2626),
            ),
            _buildSummaryCard(
              'Savings',
              monthlySave,
              Icons.savings_outlined,
              monthlySave >= 0 ? const Color(0xFF059669) : const Color(0xFFDC2626),
            ),

            const SizedBox(height: 16),

            // Yearly Summary
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                'This Year',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            _buildSummaryCard(
              'Total Income',
              yearlyIncome,
              Icons.account_balance_wallet_outlined,
              const Color(0xFF059669),
            ),
            _buildSummaryCard(
              'Total Expense',
              yearlyExpense,
              Icons.receipt_long_outlined,
              const Color(0xFFDC2626),
            ),
            _buildSummaryCard(
              'Total Savings',
              yearlySave,
              Icons.savings_outlined,
              yearlySave >= 0 ? const Color(0xFF059669) : const Color(0xFFDC2626),
            ),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}