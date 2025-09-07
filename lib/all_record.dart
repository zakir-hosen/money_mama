// all_record_page.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'sembast_helper.dart';
import 'settings_page.dart';

class AllRecordPage extends StatefulWidget {
  const AllRecordPage({super.key});

  @override
  State<AllRecordPage> createState() => _AllRecordPageState();
}

class _AllRecordPageState extends State<AllRecordPage> {
  List<Map<String, dynamic>> _incomes = [];
  List<Map<String, dynamic>> _expenses = [];
  bool _showBalanceCard = true;
  final String _selectedCurrencySymbol = '৳';

  final ScrollController _scrollController = ScrollController();

  double get _totalIncome =>
      _incomes.fold(0.0, (sum, item) => sum + (item['amount'] as num).toDouble());

  double get _totalExpense =>
      _expenses.fold(0.0, (sum, item) => sum + (item['amount'] as num).toDouble());

  double get _balance => _totalIncome - _totalExpense;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    _loadInitialData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.offset > 50 && _showBalanceCard) {
      setState(() => _showBalanceCard = false);
    } else if (_scrollController.offset <= 50 && !_showBalanceCard) {
      setState(() => _showBalanceCard = true);
    }
  }

  Future<void> _loadInitialData() async {
    await _loadIncomes();
    await _loadExpenses();
  }

  Future<void> _loadIncomes() async {
    final records = await SembastHelper.instance.getIncomes();
    if (mounted) {
      setState(() {
        _incomes = records.map((r) => {'id': r.key, ...r.value}).toList();
      });
    }
  }

  Future<void> _loadExpenses() async {
    final records = await SembastHelper.instance.getExpenses();
    if (mounted) {
      setState(() {
        _expenses = records.map((r) => {'id': r.key, ...r.value}).toList();
      });
    }
  }

  // ---------------- Add / Edit Income ----------------
  Future<void> _addIncome({Map<String, dynamic>? income}) async {
    final amountController = TextEditingController(
        text: income?['amount']?.toStringAsFixed(0) ?? '');
    DateTime selectedDate =
    income != null ? DateTime.parse(income['date']) : DateTime.now();
    String? selectedCategory = income?['category'];

    final categories = await SembastHelper.instance.getCategories();
    final incomeCategories =
    categories.where((c) => c['type'].toString().toLowerCase() == 'income').toList();

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (sfbContext, setDialogState) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          title: Text(income == null ? 'Add Income' : 'Edit Income'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountController,
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    hintText: 'Amount',
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: Theme.of(context).primaryColorLight),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  decoration: InputDecoration(
                    labelText: 'Category (Optional)',
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: Theme.of(context).primaryColorLight),
                    ),
                  ),
                  items: incomeCategories
                      .map((c) => DropdownMenuItem<String>(
                    value: c['name'],
                    child: Text(c['name']),
                  ))
                      .toList(),
                  onChanged: (value) => setDialogState(() => selectedCategory = value),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('Date: '),
                    Text(DateFormat('yyyy-MM-dd').format(selectedDate)),
                    IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: sfbContext,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (date != null) setDialogState(() => selectedDate = date);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.secondary))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
              ),
              onPressed: () async {
                final amount = double.tryParse(amountController.text.trim());
                if (amount != null && amount > 0) {
                  final data = {
                    'amount': double.parse(amount.toStringAsFixed(0)),
                    'category': selectedCategory,
                    'date': selectedDate.toIso8601String(),
                  };

                  if (income == null) {
                    await SembastHelper.instance.addIncome(data);
                  } else {
                    await SembastHelper.instance.updateIncome(income['id'], data);
                  }

                  if (!mounted) return;
                  Navigator.pop(context);
                  await _loadIncomes();
                }
              },
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- Add / Edit Expense ----------------
  Future<void> _addExpense({Map<String, dynamic>? expense}) async {
    final categories = await SembastHelper.instance.getCategories();
    final expenseCategories =
    categories.where((c) => c['type'].toString().toLowerCase() == 'expense').toList();

    final amountController =
    TextEditingController(text: expense?['amount']?.toStringAsFixed(0) ?? '');
    DateTime selectedDate =
    expense != null ? DateTime.parse(expense['date']) : DateTime.now();
    String? selectedCategory = expense?['category'];

    if (!mounted) return;

    await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (sfbContext, setDialogState) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          title: Text(expense == null ? 'Add Expense' : 'Edit Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  decoration: InputDecoration(
                    labelText: 'Category (Optional)',
                    border: OutlineInputBorder(
                        borderSide: BorderSide(color: Theme.of(context).primaryColorLight)),
                  ),
                  items: expenseCategories
                      .map((c) => DropdownMenuItem<String>(
                    value: c['name'],
                    child: Text(c['name']),
                  ))
                      .toList(),
                  onChanged: (v) => setDialogState(() => selectedCategory = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    border: OutlineInputBorder(
                        borderSide: BorderSide(color: Theme.of(context).primaryColorLight)),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('Date: '),
                    Text(DateFormat('yyyy-MM-dd').format(selectedDate)),
                    IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: sfbContext,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (date != null) setDialogState(() => selectedDate = date);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.secondary))),
            ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).primaryColor),
                onPressed: () async {
                  final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
                  if (amount > 0) {
                    final data = {
                      'amount': amount,
                      'category': selectedCategory,
                      'date': selectedDate.toIso8601String(),
                    };

                    if (expense == null) {
                      await SembastHelper.instance.addExpense(data);
                    } else {
                      await SembastHelper.instance.updateExpense(expense['id'], data);
                    }

                    if (!mounted) return;
                    Navigator.pop(context, true);
                    await _loadExpenses();
                  }
                },
                child: const Text('Save', style: TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteRecord(String type, int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: const Text('Are you sure you want to delete this record?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (type == 'Income') {
        await SembastHelper.instance.deleteIncome(id);
        await _loadIncomes();
      } else {
        await SembastHelper.instance.deleteExpense(id);
        await _loadExpenses();
      }
    }
  }

  void _showAddOptions() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.attach_money, color: Colors.green),
                title: Text('Add Income', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
                onTap: () {
                  Navigator.pop(context);
                  _addIncome();
                },
              ),
              ListTile(
                leading: Icon(Icons.money_off, color: Colors.red),
                title: Text('Add Expense', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
                onTap: () {
                  Navigator.pop(context);
                  _addExpense();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final allRecords = [
      ..._incomes.map((e) => {'type': 'Income', ...e}),
      ..._expenses.map((e) => {'type': 'Expense', ...e}),
    ];
    allRecords.sort((a, b) =>
        DateTime.parse(b['date']).compareTo(DateTime.parse(a['date'])));

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("All Records"),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: Theme.of(context).textTheme.titleLarge?.color,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: Theme.of(context).iconTheme.color),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              );
              await _loadInitialData();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: _showBalanceCard ? 100 : 0,
            curve: Curves.easeOut,
            child: _showBalanceCard
                ? Card(
              margin: const EdgeInsets.all(8).copyWith(bottom: 0),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              color: Theme.of(context).cardColor,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      "Balance: $_selectedCurrencySymbol${_balance.toStringAsFixed(2)}",
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(
                          "Income: $_selectedCurrencySymbol${_totalIncome.toStringAsFixed(2)}",
                          style: TextStyle(color: isDarkMode ? Colors.green[300] : Colors.green),
                        ),
                        Text(
                          "Expense: $_selectedCurrencySymbol${_totalExpense.toStringAsFixed(2)}",
                          style: TextStyle(color: isDarkMode ? Colors.red[300] : Colors.red),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              // Add padding at the bottom to ensure the last item is visible above the FAB
              padding: const EdgeInsets.only(bottom: 80.0),
              itemCount: allRecords.length,
              itemBuilder: (context, index) {
                final record = allRecords[index];
                final amount = (record['amount'] as num).toDouble();
                final category = record['category'] ?? 'Unknown';
                final type = record['type'];
                final color = type == 'Income' ? (isDarkMode ? Colors.green[300] : Colors.green) : (isDarkMode ? Colors.red[300] : Colors.red);

                return Dismissible(
                  key: ValueKey(record['id']),
                  background: Container(
                    color: Theme.of(context).primaryColorLight,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Icon(Icons.edit, color: Colors.white),
                  ),
                  secondaryBackground: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  confirmDismiss: (direction) async {
                    if (direction == DismissDirection.endToStart) {
                      await _deleteRecord(type, record['id']);
                      return false;
                    } else if (direction == DismissDirection.startToEnd) {
                      if (type == 'Income') {
                        _addIncome(income: record);
                      } else {
                        _addExpense(expense: record);
                      }
                      return false;
                    }
                    return false;
                  },
                  child: Card(
                    margin:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    child: ListTile(
                      title: Text(
                        category,
                        style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        DateFormat('yyyy-MM-dd').format(DateTime.parse(record['date'])),
                        style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                      ),
                      trailing: Text(
                        '${type == 'Income' ? '+' : '-'}$_selectedCurrencySymbol${amount.toStringAsFixed(2)}',
                        style: TextStyle(color: color, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: "addRecord",
        onPressed: _showAddOptions,
        backgroundColor: Theme.of(context).primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}