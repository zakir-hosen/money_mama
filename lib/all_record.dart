// all_record_page.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'money_format.dart';
import 'readable_color.dart';
import 'home_widget_sync.dart';
import 'sembast_helper.dart';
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

  final ScrollController _scrollController = ScrollController();

  double get _totalIncome => _incomes.fold(
      0.0, (sum, item) => sum + (item['amount'] as num).toDouble());

  double get _totalExpense => _expenses.fold(
      0.0, (sum, item) => sum + (item['amount'] as num).toDouble());

  double get _balance => _totalIncome - _totalExpense;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    _loadInitialData();
    addRecordRequested.addListener(_openAddFormIfRequested);
    // The "+" button may have started the app or switched to this tab.
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _openAddFormIfRequested());
  }

  /// Opens the add form when the home screen widget's "+" button asked for it.
  void _openAddFormIfRequested() {
    if (!mounted || !addRecordRequested.value) return;
    addRecordRequested.value = false;
    _showAddForm();
  }

  @override
  void dispose() {
    addRecordRequested.removeListener(_openAddFormIfRequested);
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
    final currencyCode = await SembastHelper.instance.getCurrencyCode();
    final currency = CurrencyService().findByCode(currencyCode);
    if (mounted && currency != null) {
      setState(() {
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
  Future<void> _showAddForm(
      {Map<String, dynamic>? record, String? type}) async {
    final categories = await SembastHelper.instance.getCategories();
    final allCategories = categories.where((c) => c['type'] != null).toList();

    String currentType = type ?? 'Expense';
    String? selectedCategory = record?['category'];
    final amountController = TextEditingController(
      text: record == null
          ? ''
          : _amountForEditing((record['amount'] as num).toDouble()),
    );
    String? amountError;
    // Set while a save is running so a second tap can't save the record again
    // or close the page underneath the form.
    bool isSaving = false;
    DateTime selectedDate =
        record != null ? DateTime.parse(record['date']) : DateTime.now();
    String? note = record?['note'] ?? '';
    final noteController = TextEditingController(text: note);

    if (record != null) {
      currentType = record['type'] == 'Income' ? 'Income' : 'Expense';
    }
    // The category the record had when the form opened. It may have been
    // deleted since; it is still offered so saving doesn't erase it.
    final String? originalCategory = record?['category'] as String?;
    final String originalType = currentType;

    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true, // This is crucial!
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (sfbContext, setSheetState) {
            List<Map<String, dynamic>> filteredCategories = allCategories
                .where((c) =>
                    c['type'].toString().toLowerCase() ==
                    currentType.toLowerCase())
                .toList();

            final categoryNames =
                filteredCategories.map((c) => c['name'] as String).toList();
            final keepDeletedCategory = record != null &&
                originalCategory != null &&
                originalCategory.isNotEmpty &&
                currentType == originalType &&
                !categoryNames.contains(originalCategory);

            if (selectedCategory != null &&
                !categoryNames.contains(selectedCategory) &&
                !(keepDeletedCategory &&
                    selectedCategory == originalCategory)) {
              selectedCategory = null;
            }

            // *** Wrap the Column with SingleChildScrollView ***
            return SingleChildScrollView(
              child: Container(
                padding: EdgeInsets.fromLTRB(
                    24.0,
                    20.0,
                    24.0,
                    // The MediaQuery.of(context).viewInsets.bottom + 24.0 ensures the form
                    // is pushed up to be above the keyboard, and we add some padding.
                    MediaQuery.of(context).viewInsets.bottom + 24.0),
                // No need for Column's mainAxisSize: MainAxisSize.min here anymore,
                // SingleChildScrollView will manage the height.
                child: Column(
                  mainAxisSize: MainAxisSize
                      .min, // This is still useful for the Column itself if not constrained by parent
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Handle bar
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.outline,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Title
                    Text(
                      record == null ? 'Add New Record' : 'Edit Record',
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),

                    // Type Selection
                    Row(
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
                        const SizedBox(width: 12),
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
                      // Rebuilt when the type changes, which clears the
                      // category (the lists differ).
                      key: ValueKey(currentType),
                      initialValue: selectedCategory,
                      decoration: InputDecoration(
                        labelText: 'Category (Optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface,
                      ),
                      items: [
                        ...categoryNames.map((name) => DropdownMenuItem<String>(
                              value: name,
                              child: Text(name),
                            )),
                        if (keepDeletedCategory)
                          DropdownMenuItem<String>(
                            value: originalCategory,
                            child: Text('$originalCategory (deleted)'),
                          ),
                      ],
                      onChanged: (value) {
                        setSheetState(() => selectedCategory = value);
                      },
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) {
                        if (amountError != null) {
                          setSheetState(() => amountError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Amount',
                        prefixText: _selectedCurrencySymbol,
                        errorText: amountError,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface,
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: noteController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Note (Optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Date Picker
                    InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: sfbContext,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (date != null) {
                          setSheetState(() => selectedDate = date);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: Theme.of(context).colorScheme.outline),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today,
                                color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 12),
                            Text(
                              'Date: ${DateFormat('MMM dd, yyyy').format(selectedDate)}',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        backgroundColor: currentType == 'Income'
                            ? const Color(0xFF059669)
                            : const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (isSaving) return;
                              final amount = parseAmount(amountController.text);
                              if (amount == null || amount <= 0) {
                                setSheetState(() => amountError =
                                    'Enter an amount greater than 0');
                                return;
                              }
                              if (amount > maxAmount) {
                                setSheetState(
                                    () => amountError = amountTooLargeMessage);
                                return;
                              }

                              isSaving = true;
                              setSheetState(() {});

                              final data = {
                                'amount': amount,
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
                              } else if (record['type'] == currentType) {
                                if (currentType == 'Income') {
                                  await SembastHelper.instance
                                      .updateIncome(record['id'], data);
                                } else {
                                  await SembastHelper.instance
                                      .updateExpense(record['id'], data);
                                }
                              } else {
                                // Incomes and expenses live in separate stores with their
                                // own ids, so a type change moves the record across.
                                await SembastHelper.instance.moveRecord(
                                  id: record['id'] as int,
                                  fromType: record['type'] as String,
                                  data: data,
                                );
                              }

                              // Close the form if it's still open (the user may have swiped it
                              // away during the save), then refresh the page underneath.
                              if (context.mounted) Navigator.pop(context);
                              if (!mounted) return;
                              await _loadInitialData();
                            },
                      child: Text(
                        record == null ? 'Add $currentType' : 'Save Changes',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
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

  /// Amount as typed into the edit form: "1250" or "12.75", no trailing ".00".
  String _amountForEditing(double amount) {
    if (amount == amount.roundToDouble()) return amount.toStringAsFixed(0);
    return amount.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
  }

  Widget _buildTypeButton(
      String title, String currentType, Function(String) onSelected) {
    final bool isSelected = title == currentType;
    return ElevatedButton(
      onPressed: () => onSelected(title),
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.surface,
        foregroundColor: isSelected
            ? Theme.of(context).colorScheme.onPrimary
            : Theme.of(context).colorScheme.onSurface,
        side: BorderSide(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outline,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
      child: Text(
        title,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }

  Future<void> _deleteRecord(String type, int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Confirm Deletion',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        content: Text(
          'Are you sure you want to delete this record? This action cannot be undone.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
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

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text("All Records"),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Balance Card with enhanced design
          // Replace the balance card section with this:
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: _showBalanceCard
                ? null
                : 0, // Change from fixed 120 to dynamic height
            curve: Curves.easeOut,
            child: _showBalanceCard
                ? Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(16), // Reduced from 20 to 16
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context)
                            .colorScheme
                            .outline
                            .withValues(alpha: 0.2),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context)
                              .colorScheme
                              .shadow
                              .withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: IntrinsicHeight(
                      // Add IntrinsicHeight to allow dynamic sizing
                      child: Column(
                        mainAxisSize: MainAxisSize
                            .min, // Add this to minimize column height
                        children: [
                          Text(
                            "Current Balance",
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 6), // Reduced from 8 to 6
                          Flexible(
                            // Wrap the balance text with Flexible
                            child: Text(
                              formatMoney(_balance, _selectedCurrencySymbol),
                              style: TextStyle(
                                fontSize: 22, // Reduced from 24 to 22
                                fontWeight: FontWeight.bold,
                                color: (_balance >= 0
                                        ? const Color(0xFF059669)
                                        : const Color(0xFFDC2626))
                                    .onSurface(context),
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(height: 8), // Reduced from 12 to 8
                          Flexible(
                            // Wrap the row with Flexible
                            child: Row(
                              children: [
                                _buildBalanceTile(
                                  "Income",
                                  _totalIncome,
                                  const Color(0xFF059669),
                                  Icons.trending_up,
                                ),
                                Container(
                                  height: 20, // Reduced from 30 to 20
                                  width: 1,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outline
                                      .withValues(alpha: 0.3),
                                ),
                                _buildBalanceTile(
                                  "Expense",
                                  _totalExpense,
                                  const Color(0xFFDC2626),
                                  Icons.trending_down,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Records List
          Expanded(
            child: allRecords.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 64,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No records yet',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.outline,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap the + button to add your first record',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.outline,
                              ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemCount: allRecords.length,
                    itemBuilder: (context, index) {
                      final record = allRecords[index];
                      final amount = (record['amount'] as num).toDouble();
                      final category = record['category'] ?? 'Unknown';
                      final type = record['type'];
                      final note = record['note'] ?? '';

                      final isIncome = type == 'Income';
                      final color = (isIncome
                              ? const Color(0xFF059669)
                              : const Color(0xFFDC2626))
                          .onSurface(context);

                      return Dismissible(
                        key: ValueKey(record['id']),
                        background: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.edit, color: Colors.white),
                              SizedBox(height: 4),
                              Text('Edit',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                        secondaryBackground: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.delete, color: Colors.white),
                              SizedBox(height: 4),
                              Text('Delete',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 12)),
                            ],
                          ),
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
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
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
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                isIncome
                                    ? Icons.trending_up
                                    : Icons.trending_down,
                                color: color,
                                size: 24,
                              ),
                            ),
                            title: Text(
                              category,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  DateFormat('MMM dd, yyyy')
                                      .format(DateTime.parse(record['date'])),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (note.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    note,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          fontStyle: FontStyle.italic,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                            trailing: Text(
                              '${isIncome ? '+' : '-'}${formatMoney(amount, _selectedCurrencySymbol)}',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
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
        child: const Icon(Icons.add),
      ),
    );
  }

  // And update the _buildBalanceTile method:
  Widget _buildBalanceTile(
      String label, double amount, Color color, IconData icon) {
    color = color.onSurface(context);
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 14, color: color), // Reduced icon size from 16 to 14
              const SizedBox(width: 3), // Reduced from 4 to 3
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11, // Make label text smaller
                      ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Flexible(
            child: Text(
              formatMoney(amount, _selectedCurrencySymbol),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12, // Reduced from 14 to 12
              ),
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}
