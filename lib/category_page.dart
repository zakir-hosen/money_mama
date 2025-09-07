// category_page.dart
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
    final theme = Theme.of(context);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        title: Text("নতুন ক্যাটাগরি যোগ করুন", style: theme.textTheme.titleMedium),
        content: TextField(
          controller: controller,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: "ক্যাটাগরির নাম",
            hintStyle: theme.textTheme.bodyMedium,
            border: OutlineInputBorder(
              borderSide: BorderSide(color: theme.dividerColor),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("বাতিল", style: TextStyle(color: theme.colorScheme.secondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: theme.primaryColor),
            child: Text("যোগ করুন", style: TextStyle(color: theme.colorScheme.onPrimary)),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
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
    final theme = Theme.of(context);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        title: Text("ক্যাটাগরি সম্পাদনা করুন", style: theme.textTheme.titleMedium),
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
            child: Text("বাতিল", style: TextStyle(color: theme.colorScheme.secondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: theme.primaryColor),
            child: Text("সংরক্ষণ করুন", style: TextStyle(color: theme.colorScheme.onPrimary)),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      await _sembastHelper.updateCategory(category['id'], {
        "name": result,
      });
      _loadCategories();
    }
  }

  Future<void> _deleteCategory(String id) async {
    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ক্যাটাগরি মুছুন?'),
        content: const Text('আপনি কি নিশ্চিত যে আপনি এই ক্যাটাগরি মুছে ফেলতে চান?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('বাতিল'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('মুছুন'),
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

    // Update the 'order' field for the reordered items
    for (int i = 0; i < reorderedList.length; i++) {
      reorderedList[i]['order'] = i;
    }

    // Prepare a list of all categories to update the full order
    final fullList = List<Map<String, dynamic>>.from(_allCategories);
    final List<Map<String, dynamic>> toUpdate = [];

    for (var cat in fullList) {
      if (cat['type'] == _selectedType) {
        // Find the matching reordered item to get the new order
        final reorderedCat = reorderedList.firstWhere((r) => r['id'] == cat['id']);
        toUpdate.add({'id': cat['id'], 'order': reorderedCat['order']});
      }
    }

    await _sembastHelper.updateCategoryOrders(toUpdate);
    _loadCategories();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _filteredCategories;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("ক্যাটাগরি"),
        backgroundColor: theme.appBarTheme.backgroundColor,
        titleTextStyle: theme.appBarTheme.titleTextStyle,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text("খরচ"),
                  selected: _selectedType == "Expense",
                  onSelected: (_) => setState(() => _selectedType = "Expense"),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text("আয়"),
                  selected: _selectedType == "Income",
                  onSelected: (_) => setState(() => _selectedType = "Income"),
                ),
              ],
            ),
          ),
          Divider(color: theme.dividerColor),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('কোনো ক্যাটাগরি নেই'))
                : ReorderableListView(
              onReorder: _onReorder,
              children: [
                for (final cat in filtered)
                  ListTile(
                    key: ValueKey(cat['id']),
                    leading: Icon(Icons.drag_handle, color: theme.iconTheme.color),
                    title: Text(cat['name'], style: theme.textTheme.titleMedium),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit, color: theme.iconTheme.color),
                          onPressed: () => _editCategory(cat),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete, color: theme.colorScheme.error),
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
        backgroundColor: theme.floatingActionButtonTheme.backgroundColor,
        child: Icon(Icons.add, color: theme.floatingActionButtonTheme.foregroundColor),
      ),
    );
  }
}