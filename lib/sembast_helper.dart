// sembast_helper.dart
import 'dart:async';
import 'package:sembast/sembast.dart';
import 'package:sembast_sqflite/sembast_sqflite.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';

class SembastHelper {
  // Singleton pattern
  SembastHelper._privateConstructor();
  static final SembastHelper instance = SembastHelper._privateConstructor();

  // Stores
  final _expenseStore = intMapStoreFactory.store('expenses');
  final _incomeStore = intMapStoreFactory.store('incomes');
  final _categoryStore = stringMapStoreFactory.store('categories');
  final _settingsStore = stringMapStoreFactory.store('settings');

  // Database
  final DatabaseFactory _dbFactory = getDatabaseFactorySqflite(sqflite.databaseFactory);
  Database? _db;

  // Default categories (only inserted on first run)
  final List<Map<String, dynamic>> _defaultCategories = [
    // Expense
    {'name': '🍔 Food', 'type': 'Expense', 'order': 0},
    {'name': '🚌 Transport', 'type': 'Expense', 'order': 1},
    {'name': '🛍️ Shopping', 'type': 'Expense', 'order': 2},
    {'name': '💡 Bills', 'type': 'Expense', 'order': 3},
    {'name': '❤️ Health', 'type': 'Expense', 'order': 4},
    {'name': '🎬 Entertainment', 'type': 'Expense', 'order': 5},
    {'name': '📚 Education', 'type': 'Expense', 'order': 6},
    {'name': '🏠 Rent', 'type': 'Expense', 'order': 7},
    // Income
    {'name': '💼 Salary', 'type': 'Income', 'order': 0},
    {'name': '🎁 Bonus', 'type': 'Income', 'order': 1},
    {'name': '🖥️ Freelance', 'type': 'Income', 'order': 2},
    {'name': '🏠 Rent', 'type': 'Income', 'order': 3},
  ];

  /// Initializes the database and populates default data if needed.
  Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    await dir.create(recursive: true);
    final dbPath = join(dir.path, 'my_expense.db');

    _db = await _dbFactory.openDatabase(dbPath);

    // Insert defaults only on first run.
    await _insertDefaultCategoriesIfNeeded();
  }

  // ====================
  // Expense Methods
  // ====================
  Future<int> addExpense(Map<String, dynamic> data) async {
    if (_db == null) throw Exception("Database not initialized");
    if (!data.containsKey('date')) {
      data['date'] = DateTime.now().toIso8601String();
    }
    await _updateTotal('totalExpense', (data['amount'] as num).toDouble(), add: true);
    return await _expenseStore.add(_db!, data);
  }

  Future<List<RecordSnapshot<int, Map<String, dynamic>>>> getExpenses() async {
    if (_db == null) throw Exception("Database not initialized");
    return await _expenseStore.find(_db!,
        finder: Finder(sortOrders: [
          SortOrder('date', false), // latest first
        ]));
  }

  Future<int> updateExpense(int key, Map<String, dynamic> data) async {
    if (_db == null) throw Exception("Database not initialized");
    final oldData = await _expenseStore.record(key).get(_db!);
    if (oldData != null) {
      final oldAmount = (oldData['amount'] as num).toDouble();
      await _updateTotal('totalExpense', -oldAmount, add: true);
    }
    await _updateTotal('totalExpense', (data['amount'] as num).toDouble(), add: true);
    await _expenseStore.record(key).update(_db!, data);
    return key;
  }

  Future<int> deleteExpense(int key) async {
    if (_db == null) throw Exception("Database not initialized");
    final data = await _expenseStore.record(key).get(_db!);
    if (data != null) {
      await _updateTotal('totalExpense', -(data['amount'] as num).toDouble(), add: true);
    }
    await _expenseStore.record(key).delete(_db!);
    return key;
  }

  // ====================
  // Income Methods
  // ====================
  Future<int> addIncome(Map<String, dynamic> data) async {
    if (_db == null) throw Exception("Database not initialized");
    if (!data.containsKey('date')) {
      data['date'] = DateTime.now().toIso8601String();
    }
    await _updateTotal('totalIncome', (data['amount'] as num).toDouble(), add: true);
    return await _incomeStore.add(_db!, data);
  }

  Future<List<RecordSnapshot<int, Map<String, dynamic>>>> getIncomes() async {
    if (_db == null) throw Exception("Database not initialized");
    return await _incomeStore.find(_db!,
        finder: Finder(sortOrders: [
          SortOrder('date', false), // latest first
        ]));
  }

  Future<int> updateIncome(int key, Map<String, dynamic> data) async {
    if (_db == null) throw Exception("Database not initialized");
    final oldData = await _incomeStore.record(key).get(_db!);
    if (oldData != null) {
      final oldAmount = (oldData['amount'] as num).toDouble();
      await _updateTotal('totalIncome', -oldAmount, add: true);
    }
    await _updateTotal('totalIncome', (data['amount'] as num).toDouble(), add: true);
    await _incomeStore.record(key).update(_db!, data);
    return key;
  }

  Future<int> deleteIncome(int key) async {
    if (_db == null) throw Exception("Database not initialized");
    final data = await _incomeStore.record(key).get(_db!);
    if (data != null) {
      await _updateTotal('totalIncome', -(data['amount'] as num).toDouble(), add: true);
    }
    await _incomeStore.record(key).delete(_db!);
    return key;
  }

  // ====================
  // Category Methods
  // ====================

  Future<String> addCategory(Map<String, dynamic> data) async {
    if (_db == null) throw Exception("Database not initialized");

    // Default type = expense if not provided
    if (!data.containsKey('type')) {
      data['type'] = 'Expense';
    }

    if (!data.containsKey('order')) {
      final categories = await getCategories();
      int newOrder = 0;
      final filtered = categories.where((c) => c['type'] == data['type']);
      if (filtered.isNotEmpty) {
        newOrder = (filtered.map((c) => c['order'] as int? ?? 0).reduce((a, b) => a > b ? a : b)) + 1;
      }
      data['order'] = newOrder;
    }

    final key = await _categoryStore.add(_db!, data);
    return key;
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    if (_db == null) throw Exception("Database not initialized");
    final finder = Finder(sortOrders: [SortOrder('order', true)]);
    final records = await _categoryStore.find(_db!, finder: finder);
    return records.map((r) => {'id': r.key, ...r.value}).toList();
  }

  Future<String> updateCategory(String key, Map<String, dynamic> dataToUpdate) async {
    if (_db == null) throw Exception("Database not initialized");
    await _categoryStore.record(key).update(_db!, dataToUpdate);
    return key;
  }

  Future<void> updateCategoryOrders(List<Map<String, dynamic>> categories) async {
    if (_db == null) throw Exception("Database not initialized");
    await _db!.transaction((txn) async {
      for (int i = 0; i < categories.length; i++) {
        final category = categories[i];
        if (category['id'] != null) {
          await _categoryStore.record(category['id'] as String).update(txn, {'order': i});
        }
      }
    });
  }

  Future<String> deleteCategory(String key) async {
    if (_db == null) throw Exception("Database not initialized");
    await _categoryStore.record(key).delete(_db!);
    return key;
  }

  /// Reset categories: delete all and insert defaults
  Future<void> resetCategories(List<Map<String, dynamic>> defaultCategories) async {
    if (_db == null) throw Exception("Database not initialized");
    await _db!.transaction((txn) async {
      // Delete all existing
      await _categoryStore.delete(txn);

      // Insert defaults with correct order
      for (var cat in defaultCategories) {
        await _categoryStore.add(txn, {
          'name': cat['name'],
          'type': cat['type'],
          'order': cat['order'],
        });
      }
    });
  }

  // ====================
  // Settings Methods
  // ====================
  Future<void> saveSetting(String key, dynamic value) async {
    if (_db == null) throw Exception("Database not initialized");
    await _settingsStore.record(key).put(_db!, {'value': value});
  }

  Future<dynamic> getSetting(String key, {dynamic defaultValue}) async {
    if (_db == null) throw Exception("Database not initialized");
    final record = await _settingsStore.record(key).get(_db!);
    return record?['value'] ?? defaultValue;
  }

  // ====================
  // Total Balances
  // ====================
  Future<void> _updateTotal(String key, double amount, {bool add = true}) async {
    final currentTotal = await getSetting(key, defaultValue: 0.0);
    double newTotal = currentTotal as double;
    if (add) {
      newTotal += amount;
    } else {
      newTotal = amount;
    }
    await saveSetting(key, newTotal);
  }

  // ====================
  // Helpers
  // ====================
  Future<void> _insertDefaultCategoriesIfNeeded() async {
    if (_db == null) throw Exception("Database not initialized");
    final existing = await _categoryStore.find(_db!);
    if (existing.isEmpty) {
      for (var cat in _defaultCategories) {
        await _categoryStore.add(_db!, cat);
      }
    }
  }

  Future<String> getDatabasePath() async {
    final dir = await getApplicationDocumentsDirectory();
    return join(dir.path, 'my_expense.db');
  }

  Future<void> closeDatabase() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }

  Future<void> clearAllData() async {
    if (_db == null) throw Exception("Database not initialized");
    await _expenseStore.delete(_db!);
    await _incomeStore.delete(_db!);
    await _categoryStore.delete(_db!);
    await _settingsStore.delete(_db!);
  }
}