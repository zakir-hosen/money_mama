import 'package:flutter/material.dart';
import 'sembast_helper.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({super.key});

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  final _sembastHelper = SembastHelper.instance;
  List<Map<String, dynamic>> _allCategories = [];
  String _selectedType = "Expense"; // default

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final data = await _sembastHelper.getCategories();
    setState(() {
      _allCategories = data;
    });
  }

  List<Map<String, dynamic>> get _filteredCategories =>
      _allCategories.where((c) => c['type'] == _selectedType).toList();

  Future<void> _addCategory() async {
    final controller = TextEditingController();
    final theme = Theme.of(context); // Get the current theme
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor, // Use theme's card color
        title: Text("Add New Category", style: theme.textTheme.titleMedium),
        content: TextField(
          controller: controller,
          style: theme.textTheme.bodyLarge, // Use theme's body text style
          decoration: InputDecoration(
            hintText: "Category Name",
            hintStyle:
                theme.textTheme.bodyMedium, // Use theme's hint text style
            border: OutlineInputBorder(
              borderSide: BorderSide(
                  color: theme.dividerColor), // Use theme's divider color
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel",
                style: TextStyle(color: theme.colorScheme.secondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: ElevatedButton.styleFrom(
                backgroundColor:
                    theme.primaryColor), // Use theme's primary color
            child: Text("Add",
                style: TextStyle(
                    color: theme
                        .colorScheme.onPrimary)), // Use theme's onPrimary color
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      if (await _sembastHelper.categoryNameExists(result, _selectedType)) {
        _showMessage('$_selectedType category "$result" already exists.');
        return;
      }
      final newCategory = {
        "name": result,
        "type": _selectedType,
        "order": _filteredCategories.length,
      };
      await _sembastHelper.addCategory(newCategory);
      _loadCategories();
    }
  }

  Future<void> _editCategory(Map<String, dynamic> category) async {
    final controller = TextEditingController(text: category['name']);
    final theme = Theme.of(context); // Get the current theme
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        title: Text("Edit Category", style: theme.textTheme.titleMedium),
        content: TextField(
          controller: controller,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderSide: BorderSide(color: theme.dividerColor),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel",
                style: TextStyle(color: theme.colorScheme.secondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style:
                ElevatedButton.styleFrom(backgroundColor: theme.primaryColor),
            child: Text("Save",
                style: TextStyle(color: theme.colorScheme.onPrimary)),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && result != category['name']) {
      final type = category['type'] as String? ?? _selectedType;
      if (await _sembastHelper.categoryNameExists(result, type,
          exceptKey: category['id'])) {
        _showMessage('$type category "$result" already exists.');
        return;
      }
      // Also renames the category on existing records and budgets.
      await _sembastHelper.renameCategory(category['id'], result);
      _loadCategories();
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _deleteCategory(String id) async {
    final usage = await _sembastHelper.categoryUsage(id);
    if (!mounted) return;

    // Say what depends on the category before it goes.
    final parts = <String>[
      if (usage.records > 0)
        '${usage.records} ${usage.records == 1 ? 'record uses' : 'records use'} it. '
            '${usage.records == 1 ? 'It keeps' : 'They keep'} the category name.',
      if (usage.budgets > 0)
        'Its ${usage.budgets == 1 ? 'budget' : '${usage.budgets} monthly budgets'} '
            'will be deleted.',
    ];
    final message = parts.isEmpty
        ? 'Are you sure you want to delete this category?'
        : parts.join('\n\n');

    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Category?'),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await _sembastHelper.deleteCategory(id);
      _loadCategories();
    }
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    final reorderedList = List<Map<String, dynamic>>.from(_filteredCategories);
    final item = reorderedList.removeAt(oldIndex);
    reorderedList.insert(newIndex, item);

    for (int i = 0; i < reorderedList.length; i++) {
      reorderedList[i]['order'] = i;
    }

    // Show the new order straight away so the row doesn't jump back while saving.
    setState(() {
      _allCategories = [
        ..._allCategories.where((c) => c['type'] != _selectedType),
        ...reorderedList,
      ];
    });

    // updateCategoryOrders saves each category's position in this list,
    // so it must be given the categories in their new order.
    await _sembastHelper.updateCategoryOrders(reorderedList);
    await _loadCategories();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context); // Access the current theme
    final filtered = _filteredCategories;

    return Scaffold(
      backgroundColor: theme
          .scaffoldBackgroundColor, // Use theme's scaffold background color
      appBar: AppBar(
        title: const Text("Categories"), // Translated title
        backgroundColor: theme.appBarTheme
            .backgroundColor, // Use theme's app bar background color
        titleTextStyle: theme
            .appBarTheme.titleTextStyle, // Use theme's app bar title text style
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text("Expense"), // Translated label
                  selected: _selectedType == "Expense",
                  onSelected: (_) => setState(() => _selectedType = "Expense"),
                  selectedColor: theme
                      .primaryColor, // Use theme's primary color when selected
                  labelStyle: TextStyle(
                      color: _selectedType == "Expense"
                          ? theme.colorScheme.onPrimary
                          : theme.textTheme.bodyMedium?.color),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text("Income"), // Translated label
                  selected: _selectedType == "Income",
                  onSelected: (_) => setState(() => _selectedType = "Income"),
                  selectedColor: theme
                      .primaryColor, // Use theme's primary color when selected
                  labelStyle: TextStyle(
                      color: _selectedType == "Income"
                          ? theme.colorScheme.onPrimary
                          : theme.textTheme.bodyMedium?.color),
                ),
              ],
            ),
          ),
          Divider(color: theme.dividerColor), // Use theme's divider color
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text('No categories found',
                        style: theme
                            .textTheme.bodyLarge)) // Use theme's text style
                : ReorderableListView(
                    onReorder: _onReorder,
                    // Drag from the handle right away; the default on phones needs a long press.
                    buildDefaultDragHandles: false,
                    children: [
                      for (final (index, cat) in filtered.indexed)
                        ListTile(
                          key: ValueKey(cat['id']),
                          leading: ReorderableDragStartListener(
                            index: index,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Icon(Icons.drag_handle,
                                  color: theme.iconTheme.color),
                            ),
                          ),
                          title: Text(cat['name'],
                              style: theme.textTheme
                                  .titleMedium), // Use theme's title text style
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(Icons.edit,
                                    color: theme.iconTheme
                                        .color), // Use theme's icon color
                                onPressed: () => _editCategory(cat),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete,
                                    color: theme.colorScheme
                                        .error), // Use theme's error color
                                onPressed: () => _deleteCategory(cat['id']),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addCategory,
        backgroundColor: theme.floatingActionButtonTheme
            .backgroundColor, // Use theme's FAB background color
        foregroundColor: theme.floatingActionButtonTheme
            .foregroundColor, // Use theme's FAB foreground color
        child: const Icon(Icons.add),
      ),
    );
  }
}
