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
  String _selectedCurrencyCode = 'BDT';
  String _selectedCurrencySymbol = '৳';
  String _selectedCategoryType = 'Expense'; // Expense / Income

  final List<Map<String, dynamic>> _defaultCategories = [
    // Expense
    {'name': '🍔 Food', 'type': 'Expense', 'order': 0},
    {'name': '🚌 Transport', 'type': 'Expense', 'order': 1},
    {'name': '🛍️ Shopping', 'type': 'Expense', 'order': 2},
    {'name': '💡 Bills', 'type': 'Expense', 'order': 3},
    {'name': '🏥 Health', 'type': 'Expense', 'order': 4},
    {'name': '🎮 Entertainment', 'type': 'Expense', 'order': 5},
    {'name': '📚 Education', 'type': 'Expense', 'order': 6},
    {'name': '🏠 Rent', 'type': 'Expense', 'order': 7},
    // Income
    {'name': '💰 Salary', 'type': 'Income', 'order': 0},
    {'name': '🎉 Bonus', 'type': 'Income', 'order': 1},
    {'name': '🖥️ Freelance', 'type': 'Income', 'order': 2},
    {'name': '🏠 Rent', 'type': 'Income', 'order': 3},
  ];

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

    if (categories.isEmpty) {
      // Insert default categories if database is empty
      for (var cat in _defaultCategories) {
        await _sembastHelper.addCategory(cat);
      }
      _categories = _defaultCategories;
    } else {
      _categories = categories;
    }

    if (mounted) setState(() {});
  }

  Future<void> _loadCurrency() async {
    final currencyCode =
    await _sembastHelper.getSettings('currencyCode', defaultValue: 'BDT');
    final currency = CurrencyService().findByCode(currencyCode);
    if (mounted && currency != null) {
      setState(() {
        _selectedCurrencyCode = currency.code;
        _selectedCurrencySymbol = currency.symbol;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredCategories {
    return _categories
        .where((cat) => cat['type'] == _selectedCategoryType)
        .toList();
  }

  Future<void> _addCategoryDialog(BuildContext context) async {
    final TextEditingController nameController = TextEditingController();
    String selectedType = _selectedCategoryType;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Category'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Type toggle
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('Expense'),
                    selected: selectedType == 'Expense',
                    onSelected: (_) {
                      selectedType = 'Expense';
                      (dialogContext as Element).markNeedsBuild();
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Income'),
                    selected: selectedType == 'Income',
                    onSelected: (_) {
                      selectedType = 'Income';
                      (dialogContext as Element).markNeedsBuild();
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
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter a category name')));
                  return;
                }

                final isDuplicate = _categories.any((cat) =>
                cat['name'].toString().toLowerCase() == name.toLowerCase() &&
                    cat['type'] == selectedType);

                if (isDuplicate) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Category already exists!')));
                  return;
                }

                await _sembastHelper.addCategory({
                  'name': name,
                  'type': selectedType,
                  'order': _categories.length,
                });

                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await _loadCategories();
      widget.onCategoriesUpdated();
    }
  }

  Future<void> _editCategoryDialog(Map<String, dynamic> category) async {
    final TextEditingController nameController =
    TextEditingController(text: category['name']);
    String selectedType = category['type'] ?? 'Expense';

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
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
                    selected: selectedType == 'Expense',
                    onSelected: (_) {
                      selectedType = 'Expense';
                      (dialogContext as Element).markNeedsBuild();
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Income'),
                    selected: selectedType == 'Income',
                    onSelected: (_) {
                      selectedType = 'Income';
                      (dialogContext as Element).markNeedsBuild();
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
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newName = nameController.text.trim();
                if (newName.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter a category name')));
                  return;
                }

                await _sembastHelper.updateCategory(category['id'], {
                  'name': newName,
                  'type': selectedType,
                });

                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await _loadCategories();
      widget.onCategoriesUpdated();
    }
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final filtered = _filteredCategories;
    final reordered = List<Map<String, dynamic>>.from(filtered);
    final category = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, category);

    // update _categories with new order
    int idx = 0;
    for (var cat in _categories) {
      if (cat['type'] == _selectedCategoryType) {
        cat['order'] = reordered[idx]['order'];
        idx++;
      }
    }

    setState(() {
      _categories = _categories;
    });

    await _sembastHelper.updateCategoryOrders(_categories);
    widget.onCategoriesUpdated();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Home Currency
            ListTile(
              title: const Text('Home Currency'),
              subtitle: Text('$_selectedCurrencySymbol ($_selectedCurrencyCode)'),
              trailing: const Icon(Icons.currency_exchange),
              onTap: () async {
                showCurrencyPicker(
                  context: context,
                  showFlag: true,
                  showCurrencyName: true,
                  onSelect: (Currency currency) async {
                    await _sembastHelper.saveSettings('currencyCode', currency.code);
                    await _loadCurrency();
                    widget.onCategoriesUpdated();
                  },
                );
              },
            ),
            const Divider(),
            // Expense / Income switch
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Expense'),
                  selected: _selectedCategoryType == 'Expense',
                  onSelected: (_) {
                    setState(() {
                      _selectedCategoryType = 'Expense';
                    });
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Income'),
                  selected: _selectedCategoryType == 'Income',
                  onSelected: (_) {
                    setState(() {
                      _selectedCategoryType = 'Income';
                    });
                  },
                ),
              ],
            ),
            ListTile(
              title: Text('${_selectedCategoryType} Categories'),
              trailing: IconButton(
                icon: const Icon(Icons.add_circle, color: Colors.blue),
                onPressed: () => _addCategoryDialog(context),
              ),
            ),
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _filteredCategories.length,
              onReorder: _onReorder,
              itemBuilder: (context, index) {
                final cat = _filteredCategories[index];
                return Card(
                  key: ValueKey(cat['id']),
                  child: ListTile(
                    title: Text(cat['name']),
                    leading: const Icon(Icons.drag_handle),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _editCategoryDialog(cat),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            await _sembastHelper.deleteCategory(cat['id']);
                            await _loadCategories();
                            widget.onCategoriesUpdated();
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
