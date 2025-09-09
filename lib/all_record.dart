// all_record_page.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'sembast_helper.dart';
import 'settings_page.dart';
import 'package:currency_picker/currency_picker.dart';

class AllRecordPage extends StatefulWidget {
  const AllRecordPage({super.key});

  @override
  State<AllRecordPage> createState() => _AllRecordPageState();
}

class _AllRecordPageState extends State<AllRecordPage> {
  List<Map<String, dynamic>> _incomes = [];
  List<Map<String, dynamic>> _expenses = [];
  bool _showBalanceCard = true;
  String _selectedCurrencySymbol = '৳';
  String _selectedCurrencyCode = 'BDT';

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
    await _loadCurrency();
    await _loadIncomes();
    await _loadExpenses();
  }

  Future<void> _loadCurrency() async {
    final currencyCode = await SembastHelper.instance.getSetting('currencyCode', defaultValue: 'BDT');
    final currency = CurrencyService().findByCode(currencyCode);
    if (mounted && currency != null) {
      setState(() {
        _selectedCurrencyCode = currency.code;
        _selectedCurrencySymbol = currency.symbol;
      });
    }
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

  // Unified bottom sheet for adding income and expense
  Future<void> _showAddForm({Map<String, dynamic>? record, String? type}) async {
    final categories = await SembastHelper.instance.getCategories();
    final allCategories = categories.where((c) => c['type'] != null).toList();

    String currentType = type ?? 'Expense';
    String? selectedCategory = record?['category'];
    final amountController = TextEditingController(text: record?['amount']?.toStringAsFixed(0) ?? '');
    DateTime selectedDate = record != null ? DateTime.parse(record['date']) : DateTime.now();
    String? note = record?['note'] ?? '';
    final noteController = TextEditingController(text: note);

    if (record != null) {
      currentType = record['type'] == 'Income' ? 'Income' : 'Expense';
    }

    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (sfbContext, setSheetState) {
            List<Map<String, dynamic>> filteredCategories = allCategories
                .where((c) => c['type'].toString().toLowerCase() == currentType.toLowerCase())
                .toList();

            if (selectedCategory != null && !filteredCategories.any((cat) => cat['name'] == selectedCategory)) {
              selectedCategory = null;
            }

            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Container(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: _buildTypeButton(
                            'Expense',
                            currentType,
                                (newType) {
                              setSheetState(() {
                                currentType = newType;
                                selectedCategory = null;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTypeButton(
                            'Income',
                            currentType,
                                (newType) {
                              setSheetState(() {
                                currentType = newType;
                                selectedCategory = null;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Category (Optional)',
                        border: OutlineInputBorder(),
                      ),
                      items: filteredCategories.map((c) => DropdownMenuItem<String>(
                        value: c['name'],
                        child: Text(c['name']),
                      )).toList(),
                      onChanged: (value) {
                        setSheetState(() => selectedCategory = value);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Note (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text('Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}'),
                        IconButton(
                          icon: const Icon(Icons.calendar_today),
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: sfbContext,
                              initialDate: selectedDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (date != null) setSheetState(() => selectedDate = date);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        backgroundColor: currentType == 'Income' ? Colors.green : Colors.red,
                      ),
                      onPressed: () async {
                        final amount = double.tryParse(amountController.text.trim());
                        if (amount != null && amount > 0) {
                          final data = {
                            'amount': double.parse(amount.toStringAsFixed(0)),
                            'category': selectedCategory,
                            'note': noteController.text.trim(),
                            'date': selectedDate.toIso8601String(),
                          };

                          if (record == null) {
                            if (currentType == 'Income') {
                              await SembastHelper.instance.addIncome(data);
                            } else {
                              await SembastHelper.instance.addExpense(data);
                            }
                          } else {
                            if (currentType == 'Income') {
                              await SembastHelper.instance.updateIncome(record['id'], data);
                            } else {
                              await SembastHelper.instance.updateExpense(record['id'], data);
                            }
                          }

                          if (!mounted) return;
                          Navigator.pop(context);
                          await _loadInitialData();
                        }
                      },
                      child: Text(
                        record == null ? 'Add $currentType' : 'Save',
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTypeButton(String title, String currentType, Function(String) onSelected) {
    final bool isSelected = title == currentType;
    return ElevatedButton(
      onPressed: () => onSelected(title),
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Theme.of(context).primaryColor : Theme.of(context).cardColor,
        side: BorderSide(color: Theme.of(context).primaryColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(
        title,
        style: TextStyle(
          color: isSelected ? Colors.white : Theme.of(context).primaryColor,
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
                      _showAddForm(record: record, type: type);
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
        onPressed: () => _showAddForm(),
        backgroundColor: Theme.of(context).primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
