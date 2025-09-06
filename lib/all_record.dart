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
  double _totalIncome = 0.0;
  double _totalExpense = 0.0;
  double _balance = 0.0;
  bool _showBalanceCard = true;

  String _selectedCurrencySymbol = '৳'; // Set your currency symbol here

  final ScrollController _scrollController = ScrollController();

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
    _calculateTotals();
  }

  Future<void> _loadIncomes() async {
    final records = await SembastHelper.instance.getIncomes();
    if (mounted) {
      setState(() {
        _incomes = records.map((e) => {'id': e.key, ...e.value}).toList();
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

  void _calculateTotals() {
    double incomeTotal = 0.0;
    for (var i in _incomes) {
      incomeTotal += (i['amount'] as num).toDouble();
    }

    double expenseTotal = 0.0;
    for (var e in _expenses) {
      expenseTotal += (e['amount'] as num).toDouble();
    }

    setState(() {
      _totalIncome = incomeTotal;
      _totalExpense = expenseTotal;
      _balance = _totalIncome - _totalExpense;
    });
  }

  Future<void> _showIncomeDialog({Map<String, dynamic>? income}) async {
    final amountController = TextEditingController(
        text: income?['amount']?.toStringAsFixed(0) ?? '');
    DateTime selectedDate =
        income != null ? DateTime.parse(income['date']) : DateTime.now();
    String? selectedCategory = income?['category'];

    final categories = await SembastHelper.instance.getCategories();
    final incomeCategories =
        categories.where((c) => c['type'] == 'Income').toList();

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (sfbContext, setDialogState) => AlertDialog(
          backgroundColor: Colors.blue[50],
          title: Text(income == null ? 'Add Income' : 'Edit Income'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    hintText: 'Amount',
                    border: UnderlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButton<String?>(
                  value: selectedCategory,
                  hint: const Text('Select Category (Optional)'),
                  onChanged: (v) => setDialogState(() => selectedCategory = v),
                  items: incomeCategories
                      .map((c) => DropdownMenuItem<String?>(
                            value: c['name'],
                            child: Text(c['name']),
                          ))
                      .toList(),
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
                        if (date != null)
                          setDialogState(() => selectedDate = date);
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
                child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              onPressed: () async {
                final amount = double.tryParse(amountController.text);
                if (amount != null && amount > 0) {
                  final data = {
                    'amount': double.parse(amount.toStringAsFixed(0)),
                    'category': selectedCategory,
                    'date': selectedDate.toIso8601String(),
                  };

                  if (income == null) {
                    await SembastHelper.instance.addIncome(data);
                  } else {
                    await SembastHelper.instance
                        .updateIncome(income['id'], data);
                  }

                  if (!mounted) return;
                  Navigator.pop(context);
                  await _loadIncomes();
                  _calculateTotals();
                }
              },
              child: const Text(
                'Save',
                style: TextStyle(
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showExpenseDialog({Map<String, dynamic>? expense}) async {
    final amountController = TextEditingController(
        text: expense?['amount']?.toStringAsFixed(0) ?? '');
    DateTime selectedDate =
        expense != null ? DateTime.parse(expense['date']) : DateTime.now();
    String? selectedCategory = expense?['category'];

    final categories = await SembastHelper.instance.getCategories();
    final expenseCategories =
        categories.where((c) => c['type'] == 'Expense').toList();

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (sfbContext, setDialogState) => AlertDialog(
          backgroundColor: Colors.blue[50],
          title: Text(expense == null ? 'Add Expense' : 'Edit Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    hintText: 'Amount',
                    border: UnderlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButton<String?>(
                  value: selectedCategory,
                  hint: const Text('Select Category (Optional)'),
                  onChanged: (v) => setDialogState(() => selectedCategory = v),
                  items: expenseCategories
                      .map((c) => DropdownMenuItem<String?>(
                            value: c['name'],
                            child: Text(c['name']),
                          ))
                      .toList(),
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
                        if (date != null)
                          setDialogState(() => selectedDate = date);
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
                child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              onPressed: () async {
                final amount = double.tryParse(amountController.text);
                if (amount != null && amount > 0) {
                  final data = {
                    'amount': double.parse(amount.toStringAsFixed(0)),
                    'category': selectedCategory,
                    'date': selectedDate.toIso8601String(),
                  };

                  if (expense == null) {
                    await SembastHelper.instance.addExpense(data);
                  } else {
                    await SembastHelper.instance
                        .updateExpense(expense['id'], data);
                  }

                  if (!mounted) return;
                  Navigator.pop(context);
                  await _loadExpenses();
                  _calculateTotals();
                }
              },
              child: const Text(
                'Save',
                style: TextStyle(
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allRecords = [
      ..._incomes.map((e) => {'type': 'Income', ...e}),
      ..._expenses.map((e) => {'type': 'Expense', ...e})
    ];
    allRecords.sort((a, b) =>
        DateTime.parse(b['date']).compareTo(DateTime.parse(a['date'])));

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Records'),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsPage(
                    onCategoriesUpdated: () async {
                      await _loadIncomes();
                      await _loadExpenses();
                      _calculateTotals();
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (_showBalanceCard)
            Card(
              margin: const EdgeInsets.all(10),
              color: Colors.blue,
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: Colors.white, width: 1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Balance',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // First row: Balance
                    Text(
                      '$_selectedCurrencySymbol${(_totalIncome - _totalExpense).toStringAsFixed(2)}',
                      style: TextStyle(
                        color: (_totalIncome - _totalExpense) >= 0
                            ? Colors.white
                            : Colors.white54,
                        fontSize: 28.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    // Second row: Income & Expense
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Income:',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 16.0),
                              ),
                              Text(
                                '$_selectedCurrencySymbol${_totalIncome.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Expense:',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 16.0),
                              ),
                              Text(
                                '$_selectedCurrencySymbol${_totalExpense.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 5),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              itemCount: allRecords.length,
              itemBuilder: (context, index) {
                final record = allRecords[index];
                final amount = (record['amount'] as num).toDouble();
                final category = record['category'];
                final type = record['type'];
                final color = type == 'Income' ? Colors.green : Colors.red;

                return Dismissible(
                  key: ValueKey(record['id']),
                  background: Container(
                    color: Colors.blue,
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
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Confirm Delete'),
                          content: const Text(
                              'Are you sure you want to delete this record?'),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.of(ctx).pop(false),
                                child: const Text('Cancel')),
                            ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red),
                                onPressed: () => Navigator.of(ctx).pop(true),
                                child: const Text(
                                  'Delete',
                                  style: TextStyle(
                                    color: Colors.white,
                                  ),
                                )),
                          ],
                        ),
                      );
                      return confirm ?? false;
                    } else if (direction == DismissDirection.startToEnd) {
                      if (type == 'Income') {
                        _showIncomeDialog(income: record);
                      } else {
                        _showExpenseDialog(expense: record);
                      }
                      return false;
                    }
                    return false;
                  },
                  onDismissed: (direction) async {
                    if (direction == DismissDirection.endToStart) {
                      if (type == 'Income') {
                        await SembastHelper.instance.deleteIncome(record['id']);
                        await _loadIncomes();
                      } else {
                        await SembastHelper.instance
                            .deleteExpense(record['id']);
                        await _loadExpenses();
                      }
                      _calculateTotals();
                    }
                  },
                  child: Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    elevation: 0, // minimal shadow
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: Colors.grey.shade300, width: 1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListTile(
                      title: Text(
                        category != null && category.isNotEmpty
                            ? category
                            : 'Unknown',
                      ),
                      subtitle: Text(DateFormat('yyyy-MM-dd')
                          .format(DateTime.parse(record['date']))),
                      trailing: Text(
                        '${type == 'Income' ? '+' : '-'}$_selectedCurrencySymbol${amount.toStringAsFixed(0)}',
                        style: TextStyle(
                            color: color, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'addIncome',
            onPressed: () => _showIncomeDialog(),
            backgroundColor: Colors.green,
            child: const Icon(
              Icons.add,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: 'addExpense',
            onPressed: () => _showExpenseDialog(),
            backgroundColor: Colors.red,
            child: const Icon(
              Icons.remove,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
