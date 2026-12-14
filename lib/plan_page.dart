import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'money_format.dart';
import 'readable_color.dart';
import 'sembast_helper.dart';
import 'package:currency_picker/currency_picker.dart';

class PlanPage extends StatefulWidget {
  const PlanPage({super.key});

  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  DateTime _selectedMonth = DateTime.now();
  List<Map<String, dynamic>> _expenseCategories = [];
  List<Map<String, dynamic>> _plans = [];
  List<Map<String, dynamic>> _actualExpenses = [];
  String _selectedCurrencySymbol = '৳';

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  String get _monthYearKey => DateFormat('yyyy-MM').format(_selectedMonth);

  Future<void> _loadInitialData() async {
    await _loadCurrency();
    await _loadCategories();
    await _loadPlanAndExpenses();
  }

  Future<void> _loadCurrency() async {
    final currencyCode = await SembastHelper.instance.getCurrencyCode();
    final currency = CurrencyService().findByCode(currencyCode);
    if (mounted && currency != null) {
      setState(() {
        _selectedCurrencySymbol = currency.symbol;
      });
    }
  }

  Future<void> _loadCategories() async {
    // Only load Expense categories for planning
    final categories = await SembastHelper.instance.getExpenseCategories();
    if (mounted) {
      setState(() {
        _expenseCategories = categories;
      });
    }
  }

  Future<void> _loadPlanAndExpenses() async {
    final monthYearKey = _monthYearKey;

    // Load plans for the selected month
    final plans = await SembastHelper.instance.getPlans(monthYearKey);

    // Load actual expenses for the selected month
    final expensesSnapshots =
        await SembastHelper.instance.getExpenses(monthYear: monthYearKey);
    final actualExpenses =
        expensesSnapshots.map((r) => {'id': r.key, ...r.value}).toList();

    if (mounted) {
      setState(() {
        _plans = plans;
        _actualExpenses = actualExpenses;
      });
    }
  }

  // FIX: Change categoryId type to String, as category IDs are stored as Strings (names) in Sembast.
  double _getPlannedAmount(String categoryId) {
    final plan = _plans.firstWhere(
      (p) => p['categoryId'] == categoryId,
      orElse: () => {'plannedAmount': 0.0},
    );
    // Ensure the amount is returned as double, defaulting to 0.0
    return (plan['plannedAmount'] as num).toDouble();
  }

  double _getActualSpent(String categoryName) {
    return _actualExpenses
        .where((e) => e['category'] == categoryName)
        .fold(0.0, (sum, item) => sum + (item['amount'] as num).toDouble());
  }

  Future<void> _selectMonth(BuildContext context) async {
    // Simplified month selection using standard DatePicker.
    final DateTime? datePicked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDatePickerMode:
          DatePickerMode.year, // Start in year mode for easier year selection
    );

    if (datePicked != null && mounted) {
      setState(() {
        // We only care about the year and month
        _selectedMonth = DateTime(datePicked.year, datePicked.month, 1);
      });
      _loadPlanAndExpenses(); // Reload data for the new month
    }
  }

  Future<void> _showBudgetInput(Map<String, dynamic> category) async {
    // FIX: Cast category ID to String (category name) as per SembastHelper setup.
    final categoryId = category['id'] as String;
    final currentAmount = _getPlannedAmount(categoryId);
    final amountController = TextEditingController(
        text: currentAmount > 0 ? _amountForEditing(currentAmount) : '');
    String? amountError;
    // Set while saving so a second tap can't close the page under the sheet.
    bool isSaving = false;
    final theme = Theme.of(context);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
            builder: (context, setSheetState) => SingleChildScrollView(
                  child: Container(
                    padding: EdgeInsets.fromLTRB(24.0, 20.0, 24.0,
                        MediaQuery.of(context).viewInsets.bottom + 24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                                color: theme.colorScheme.outline,
                                borderRadius: BorderRadius.circular(2)),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Set Budget for ${category['name']}',
                          style: theme.textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        TextField(
                          controller: amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          autofocus: true,
                          onChanged: (_) {
                            if (amountError != null)
                              setSheetState(() => amountError = null);
                          },
                          decoration: InputDecoration(
                            labelText: 'Monthly Budget',
                            helperText: 'Enter 0 to remove the budget',
                            errorText: amountError,
                            prefixText: _selectedCurrencySymbol,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                            filled: true,
                            fillColor: theme.colorScheme.background,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 52),
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if (isSaving) return;
                                  // An empty box is rejected rather than
                                  // silently saved as 0.
                                  final amount =
                                      parseAmount(amountController.text);
                                  if (amount == null || amount < 0) {
                                    setSheetState(() => amountError =
                                        'Enter an amount (0 or more)');
                                    return;
                                  }
                                  if (amount > maxAmount) {
                                    setSheetState(() =>
                                        amountError = amountTooLargeMessage);
                                    return;
                                  }

                                  isSaving = true;
                                  setSheetState(() {});

                                  final data = {
                                    'monthYear': _monthYearKey,
                                    // FIX: categoryId is now a String
                                    'categoryId': categoryId,
                                    'categoryName': category[
                                        'name'], // Store name for easier debugging/queries
                                    'plannedAmount': amount,
                                  };

                                  await SembastHelper.instance.savePlan(data);

                                  // Close the form if it's still open (the user may have swiped it
                                  // away during the save), then refresh the page underneath.
                                  if (context.mounted) Navigator.pop(context);
                                  if (!mounted) return;
                                  await _loadPlanAndExpenses();
                                },
                          child: const Text(
                            'Save Budget',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ));
      },
    );
  }

  /// Amount as shown when editing: "1500" or "1500.5", no trailing ".00".
  String _amountForEditing(double amount) {
    if (amount == amount.roundToDouble()) return amount.toStringAsFixed(0);
    return amount.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Only count budgets of categories that still exist; a deleted category's
    // budget has no row to show or edit it.
    final categoryIds = _expenseCategories.map((c) => c['id']).toSet();
    final totalPlanned = _plans
        .where((p) => categoryIds.contains(p['categoryId']))
        .fold(0.0, (sum, p) => sum + (p['plannedAmount'] as num).toDouble());
    final totalActual = _actualExpenses.fold(
        0.0, (sum, e) => sum + (e['amount'] as num).toDouble());
    final totalRemaining = totalPlanned - totalActual;
    final isOverspent = totalRemaining < 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Monthly Budget Planner"),
        automaticallyImplyLeading: false,
      ),
      // One scrolling list (summary card first, then a row per category), so
      // the budget rows stay reachable in landscape and on small screens.
      body: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80.0),
        itemCount: _expenseCategories.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Month Selector and Summary Card
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            onTap: () => _selectMonth(context),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  DateFormat('MMMM yyyy')
                                      .format(_selectedMonth),
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: theme.colorScheme.primary
                                        .onCard(context),
                                  ),
                                ),
                                Icon(Icons.calendar_today,
                                    color: theme.colorScheme.primary
                                        .onCard(context),
                                    size: 20),
                              ],
                            ),
                          ),
                          const Divider(height: 20),
                          _buildSummaryRow('Planned Budget', totalPlanned,
                              theme.colorScheme.primary),
                          _buildSummaryRow('Actual Spent', totalActual,
                              theme.colorScheme.error),
                          const Divider(height: 16),
                          _buildSummaryRow(
                            isOverspent ? 'OVERSPENT' : 'Remaining',
                            totalRemaining.abs(),
                            isOverspent
                                ? theme.colorScheme.error
                                : const Color(0xFF059669),
                            isBold: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_expenseCategories.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      "No Expense Categories found. Please add some in Settings > Manage Categories.",
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            );
          }

          final category = _expenseCategories[index - 1];
          // FIX: Cast category ID to String
          final categoryId = category['id'] as String;
          final planned = _getPlannedAmount(categoryId);
          final actual = _getActualSpent(category['name']);
          final remaining = planned - actual;
          final statusColor = (remaining < 0
                  ? theme.colorScheme.error
                  : (remaining > 0
                      ? const Color(0xFF059669)
                      : theme.colorScheme.onSurface.withOpacity(0.6)))
              .onCard(context);

          final progress = planned > 0
              ? (actual / planned).clamp(0.0, 1.0)
              : (actual > 0 ? 1.0 : 0.0);

          return Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: InkWell(
              onTap: () => _showBudgetInput(category),
              child: Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // A long name wraps, so the edit icon stays visible.
                          Expanded(
                            child: Text(
                              category['name'],
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.edit,
                              size: 18,
                              color:
                                  theme.colorScheme.onSurface.withOpacity(0.7)),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Progress Bar
                      LinearProgressIndicator(
                        value: progress,
                        backgroundColor:
                            theme.colorScheme.outline.withOpacity(0.5),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          remaining < 0
                              ? theme.colorScheme.error
                              : theme.colorScheme.primary,
                        ),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 8),

                      // Details Row: three equal columns whose amounts shrink
                      // to fit, so large font sizes don't make them collide.
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _detailColumn(
                            'Planned',
                            formatMoney(planned, _selectedCurrencySymbol),
                            CrossAxisAlignment.start,
                          ),
                          const SizedBox(width: 8),
                          _detailColumn(
                            'Spent',
                            formatMoney(actual, _selectedCurrencySymbol),
                            CrossAxisAlignment.center,
                          ),
                          const SizedBox(width: 8),
                          _detailColumn(
                            remaining < 0 ? 'Overspent' : 'Remaining',
                            formatMoney(
                                remaining.abs(), _selectedCurrencySymbol),
                            CrossAxisAlignment.end,
                            color: statusColor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// One of the Planned / Spent / Remaining columns on a budget row.
  Widget _detailColumn(String label, String amount, CrossAxisAlignment align,
      {Color? color}) {
    final theme = Theme.of(context);
    final alignment = switch (align) {
      CrossAxisAlignment.start => Alignment.centerLeft,
      CrossAxisAlignment.end => Alignment.centerRight,
      _ => Alignment.center,
    };
    return Expanded(
      child: Column(
        crossAxisAlignment: align,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: alignment,
            child: Text(label, style: theme.textTheme.bodySmall, maxLines: 1),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: alignment,
            child: Text(
              amount,
              maxLines: 1,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, double amount, Color color,
      {bool isBold = false}) {
    final theme = Theme.of(context);
    color = color.onCard(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isBold ? color : theme.colorScheme.onSurface,
            ),
          ),
          Text(
            formatMoney(amount, _selectedCurrencySymbol),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
