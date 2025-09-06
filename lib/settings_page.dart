import 'package:flutter/material.dart';
import 'package:currency_picker/currency_picker.dart';
import 'sembast_helper.dart';

class SettingsPage extends StatefulWidget {
  final VoidCallback onCategoriesUpdated;
  const SettingsPage({super.key, required this.onCategoriesUpdated});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _sembastHelper = SembastHelper.instance;
  List<Map<String, dynamic>> _categories = [];
  String _selectedCurrencyCode = 'BDT'; // default currency
  String _selectedCurrencySymbol = '৳';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _loadCategories();
    await _loadCurrency();
  }

  Future<void> _loadCategories() async {
    final categories = await _sembastHelper.getCategories();
    if (mounted) {
      setState(() {
        _categories = categories;
      });
    }
  }

  Future<void> _loadCurrency() async {
    final currencyCode = await _sembastHelper.getSettings('currencyCode', defaultValue: 'BDT');
    final currency = CurrencyService().findByCode(currencyCode);
    if (mounted && currency != null) {
      setState(() {
        _selectedCurrencyCode = currency.code;
        _selectedCurrencySymbol = currency.symbol;
      });
    }
  }

  // ====================
  // Add Category Dialog
  // ====================
  Future<void> _addCategoryDialog(BuildContext context) async {
    final TextEditingController nameController = TextEditingController();
    String selectedType = 'expense'; // default type

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Add Category'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text('Expense'),
                        selected: selectedType == 'expense',
                        onSelected: (selected) {
                          setStateDialog(() {
                            selectedType = 'expense';
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Income'),
                        selected: selectedType == 'income',
                        onSelected: (selected) {
                          setStateDialog(() {
                            selectedType = 'income';
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Category Name',
                      hintText: 'Enter category name',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  child: const Text('Cancel'),
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
                ElevatedButton(
                  child: const Text('Add'),
                  onPressed: () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter a category name')),
                      );
                      return;
                    }

                    final isDuplicate = _categories.any((cat) =>
                    cat['type'] == selectedType &&
                        (cat['name'] as String).toLowerCase() == name.toLowerCase());
                    if (isDuplicate) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Category already exists!')),
                      );
                      return;
                    }

                    await _sembastHelper.addCategory({'name': name, 'type': selectedType});
                    Navigator.of(dialogContext).pop(true);
                  },
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      await _loadCategories();
      widget.onCategoriesUpdated();
    }
  }

  // ====================
  // Edit Category Dialog
  // ====================
  Future<void> _editCategoryDialog(Map<String, dynamic> category) async {
    final TextEditingController nameController = TextEditingController(text: category['name']);
    String selectedType = category['type'] ?? 'expense';

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Edit Category'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text('Expense'),
                        selected: selectedType == 'expense',
                        onSelected: (_) {
                          setStateDialog(() => selectedType = 'expense');
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Income'),
                        selected: selectedType == 'income',
                        onSelected: (_) {
                          setStateDialog(() => selectedType = 'income');
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Category Name',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  child: const Text('Cancel'),
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
                ElevatedButton(
                  child: const Text('Save'),
                  onPressed: () async {
                    final newName = nameController.text.trim();
                    if (newName.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter a category name')),
                      );
                      return;
                    }

                    final isDuplicate = _categories.any((cat) =>
                    cat['id'] != category['id'] &&
                        cat['type'] == selectedType &&
                        (cat['name'] as String).toLowerCase() == newName.toLowerCase());
                    if (isDuplicate) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Category already exists!')),
                      );
                      return;
                    }

                    await _sembastHelper.updateCategory(category['id'], {
                      'name': newName,
                      'type': selectedType,
                    });
                    Navigator.of(dialogContext).pop(true);
                  },
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      await _loadCategories();
      widget.onCategoriesUpdated();
    }
  }

  // ====================
  // Delete Category
  // ====================
  Future<void> _confirmDeleteCategory(String categoryId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Category'),
        content: const Text(
            'Are you sure you want to delete this category?\nAll linked expenses/incomes will show as "Unknown".'),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await _sembastHelper.deleteCategory(categoryId);
      await _loadCategories();
      widget.onCategoriesUpdated();
    }
  }

  // ====================
  // Reorder Categories
  // ====================
  Future<void> _onReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final reordered = List<Map<String, dynamic>>.from(_categories);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);

    setState(() => _categories = reordered);
    await _sembastHelper.updateCategoryOrders(_categories);
    widget.onCategoriesUpdated();
  }

  // ====================
  // Home Currency Picker
  // ====================
  void _showCurrencyPicker() {
    showCurrencyPicker(
      context: context,
      showFlag: true,
      showCurrencyName: true,
      onSelect: (Currency currency) async {
        await _sembastHelper.saveSettings('currencyCode', currency.code);
        await _loadCurrency();
      },
    );
  }

  // ====================
  // Build UI
  // ====================
  @override
  Widget build(BuildContext context) {
    final expenseCategories =
    _categories.where((c) => c['type'] == 'expense').toList();
    final incomeCategories =
    _categories.where((c) => c['type'] == 'income').toList();

    Widget buildCategoryList(String title, List<Map<String, dynamic>> list) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.grey.withValues(alpha: 0.1), blurRadius: 4, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.add_circle, color: Colors.blue),
                onPressed: () => _addCategoryDialog(context),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 200,
              child: ReorderableListView.builder(
                itemCount: list.length,
                onReorder: _onReorder,
                itemBuilder: (context, index) {
                  final category = list[index];
                  return Card(
                    key: ValueKey(category['id']),
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      leading: const Icon(Icons.drag_handle, color: Colors.grey),
                      title: Text(category['name']),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                            onPressed: () => _editCategoryDialog(category),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                            onPressed: () => _confirmDeleteCategory(category['id']),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), elevation: 0),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Home Currency
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                title: const Text('Home Currency'),
                subtitle: Text('$_selectedCurrencySymbol ($_selectedCurrencyCode)'),
                trailing: const Icon(Icons.edit),
                onTap: _showCurrencyPicker,
              ),
            ),
            buildCategoryList('Expense Categories', expenseCategories),
            buildCategoryList('Income Categories', incomeCategories),
            const SizedBox(height: 20),
            // App info
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, color: Colors.grey.shade600, size: 16),
                  const SizedBox(width: 8),
                  Text('Money Mama v1.0', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
