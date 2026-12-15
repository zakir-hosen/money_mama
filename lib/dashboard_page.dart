import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'money_format.dart';
import 'readable_color.dart';
import 'package:currency_picker/currency_picker.dart';
import 'sembast_helper.dart'; // Assume this file contains the database helper

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<Map<String, dynamic>> _dataFuture;

  String _selectedCurrencySymbol = '৳';
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  List<Map<String, dynamic>> _expenses = [];
  List<Map<String, dynamic>> _incomes = [];

  @override
  void initState() {
    super.initState();
    _dataFuture = _fetchAllData();
  }

  Future<Map<String, dynamic>> _fetchAllData() async {
    final currencyCode = await SembastHelper.instance.getCurrencyCode();
    final currency = CurrencyService().findByCode(currencyCode);

    if (mounted && currency != null) {
      setState(() {
        _selectedCurrencySymbol = currency.symbol;
      });
    }

    final expenses = await SembastHelper.instance.getExpenses();
    final incomes = await SembastHelper.instance.getIncomes();

    _expenses = expenses.map((e) => {'id': e.key, ...e.value}).toList();
    _incomes = incomes.map((e) => {'id': e.key, ...e.value}).toList();

    return {
      'expenses': _expenses,
      'incomes': _incomes,
    };
  }

  Future<void> _refreshData() async {
    setState(() {
      _dataFuture = _fetchAllData();
    });
  }

  void _showMonthPicker() {
    int pickerYear = _selectedYear;
    // Allow moving forward to the latest year that has records (some records
    // are dated ahead), and never less than the current year.
    final latestYear = [
      DateTime.now().year,
      ...[
        ..._expenses,
        ..._incomes
      ].map((r) => DateTime.tryParse(r['date']?.toString() ?? '')?.year ?? 0),
    ].reduce((a, b) => a > b ? a : b);
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final theme = Theme.of(context);
            // Landscape has little height: 2 rows of 6 fit, 4 rows of 3
            // don't and had to be scrolled.
            final landscape =
                MediaQuery.of(context).orientation == Orientation.landscape;
            return AlertDialog(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Previous year',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setDialogState(() => pickerYear--),
                  ),
                  Text('$pickerYear'),
                  IconButton(
                    tooltip: 'Next year',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: pickerYear >= latestYear
                        ? null
                        : () => setDialogState(() => pickerYear++),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: landscape ? 6 : 3,
                  childAspectRatio: landscape ? 2.5 : 2,
                  children: List.generate(12, (index) {
                    final month = index + 1;
                    final isSelected =
                        month == _selectedMonth && pickerYear == _selectedYear;
                    return Padding(
                      padding: const EdgeInsets.all(4),
                      child: TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor:
                              isSelected ? theme.colorScheme.primary : null,
                          foregroundColor:
                              isSelected ? theme.colorScheme.onPrimary : null,
                        ),
                        onPressed: () {
                          setState(() {
                            _selectedMonth = month;
                            _selectedYear = pickerYear;
                          });
                          Navigator.of(dialogContext).pop();
                        },
                        child: Text(DateFormat.MMM()
                            .format(DateTime(pickerYear, month))),
                      ),
                    );
                  }),
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<Map<String, dynamic>> _getTopItems({
    required List<Map<String, dynamic>> list,
    required int month,
    required int year,
  }) {
    // 1. Filter by month and year
    final filtered = list.where((item) {
      final date = DateTime.parse(item['date']);
      return date.month == month && date.year == year;
    }).toList();

    // 2. Aggregate data by category
    final Map<String, double> categorySums = {};
    for (var item in filtered) {
      final category = item['category']?.toString() ?? 'Unknown';
      final amount = (item['amount'] as num).toDouble();
      categorySums.update(category, (value) => value + amount,
          ifAbsent: () => amount);
    }

    // 3. Convert aggregated map to a list of maps
    final aggregatedList = categorySums.entries.map((entry) {
      return {'category': entry.key, 'amount': entry.value};
    }).toList();

    // 4. Sort in descending order by amount
    aggregatedList
        .sort((a, b) => (b['amount'] as num).compareTo(a['amount'] as num));

    return aggregatedList.take(5).toList();
  }

  Widget _buildTopItemCard(Map<String, dynamic> item,
      {required bool isExpense, required double totalAmount}) {
    final theme = Theme.of(context);
    final String category = item['category'] ?? 'Unknown';
    final double amount = (item['amount'] as num).toDouble();
    final double progress = totalAmount > 0 ? (amount / totalAmount) : 0.0;

    // Cards here are drawn on colorScheme.surface; keep the amount readable
    // on it in every theme.
    final color = readableOn(
        isExpense ? const Color(0xFFDC2626) : const Color(0xFF059669),
        theme.colorScheme.surface);
    final backgroundColor = isExpense
        ? const Color(0xFFDC2626).withValues(alpha: 0.1)
        : const Color(0xFF059669).withValues(alpha: 0.1);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.05),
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
                child: Text(
                  category,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                formatMoney(amount, _selectedCurrencySymbol),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor:
                        theme.colorScheme.outline.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyTopList() {
    final monthlyExpenseTotal = _expenses
        .where((e) =>
            DateTime.parse(e['date']).month == _selectedMonth &&
            DateTime.parse(e['date']).year == _selectedYear)
        .fold<double>(0, (prev, e) => prev + (e['amount'] as num).toDouble());

    final monthlyIncomeTotal = _incomes
        .where((e) =>
            DateTime.parse(e['date']).month == _selectedMonth &&
            DateTime.parse(e['date']).year == _selectedYear)
        .fold<double>(0, (prev, e) => prev + (e['amount'] as num).toDouble());

    final topExpenses = _getTopItems(
        list: _expenses, month: _selectedMonth, year: _selectedYear);
    final topIncomes = _getTopItems(
        list: _incomes, month: _selectedMonth, year: _selectedYear);

    final hasAnyData = topExpenses.isNotEmpty || topIncomes.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // The title gives way (ellipsis) so the month button always
              // fits, even at large font sizes.
              Flexible(
                child: Text(
                  'Top of ${DateFormat.MMMM().format(DateTime(_selectedYear, _selectedMonth))}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _showMonthPicker,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .outline
                          .withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        DateFormat('MMM yyyy')
                            .format(DateTime(_selectedYear, _selectedMonth)),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const Icon(Icons.arrow_drop_down, size: 20),
                    ],
                  ),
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
                color: Theme.of(context)
                    .colorScheme
                    .outline
                    .withValues(alpha: 0.2),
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
                    color: const Color(0xFFDC2626).onPage(context),
                  ),
            ),
          ),
          ...topExpenses.map((e) => _buildTopItemCard(e,
              isExpense: true, totalAmount: monthlyExpenseTotal)),
        ],
        if (topIncomes.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Top Incomes',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF059669).onPage(context),
                  ),
            ),
          ),
          ...topIncomes.map((e) => _buildTopItemCard(e,
              isExpense: false, totalAmount: monthlyIncomeTotal)),
        ],
      ],
    );
  }

  Widget _buildSummaryCard(
      String title, double value, IconData icon, Color color) {
    final theme = Theme.of(context);
    color = readableOn(color, theme.colorScheme.surface);
    final negative =
        readableOn(const Color(0xFFDC2626), theme.colorScheme.surface);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.05),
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
              color: color.withValues(alpha: 0.1),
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
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatMoney(value, _selectedCurrencySymbol),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: value >= 0 ? color : negative,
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
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Dashboard'),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: FutureBuilder<Map<String, dynamic>>(
          future: _dataFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            } else {
              // Data is ready, perform calculations and build UI
              final monthlyExpense = _expenses
                  .where((e) =>
                      DateTime.parse(e['date']).month == _selectedMonth &&
                      DateTime.parse(e['date']).year == _selectedYear)
                  .fold<double>(
                      0, (prev, e) => prev + (e['amount'] as num).toDouble());

              final monthlyIncome = _incomes
                  .where((e) =>
                      DateTime.parse(e['date']).month == _selectedMonth &&
                      DateTime.parse(e['date']).year == _selectedYear)
                  .fold<double>(
                      0, (prev, e) => prev + (e['amount'] as num).toDouble());

              final monthlySave = monthlyIncome - monthlyExpense;

              final yearlyExpense = _expenses
                  .where((e) => DateTime.parse(e['date']).year == _selectedYear)
                  .fold<double>(
                      0, (prev, e) => prev + (e['amount'] as num).toDouble());

              final yearlyIncome = _incomes
                  .where((e) => DateTime.parse(e['date']).year == _selectedYear)
                  .fold<double>(
                      0, (prev, e) => prev + (e['amount'] as num).toDouble());

              final yearlySave = yearlyIncome - yearlyExpense;

              return ListView(
                children: [
                  _buildMonthlyTopList(),
                  const SizedBox(height: 24),

                  // Summary Section
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      'Summary',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),

                  // Monthly Summary
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Text(
                      DateFormat('MMMM yyyy')
                          .format(DateTime(_selectedYear, _selectedMonth)),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .onPage(context),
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
                    monthlySave >= 0
                        ? const Color(0xFF059669)
                        : const Color(0xFFDC2626),
                  ),
                  const SizedBox(height: 16),

                  // Yearly Summary
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Text(
                      'Year $_selectedYear',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .onPage(context),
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
                    yearlySave >= 0
                        ? const Color(0xFF059669)
                        : const Color(0xFFDC2626),
                  ),
                  const SizedBox(height: 100),
                ],
              );
            }
          },
        ),
      ),
    );
  }
}
