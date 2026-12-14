import 'dart:async';
import 'dart:convert'; // Required for JSON encoding/decoding
import 'dart:io'; // Required for File access
import 'dart:typed_data'; // NEW: Required for Uint8List for file export
import 'package:sembast/sembast.dart';
import 'package:sembast_sqflite/sembast_sqflite.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import 'backup_validator.dart';
import 'home_widget_sync.dart';

class SembastHelper {
  // Singleton pattern for a single instance of the helper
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

  // LOCAL FILE INTEGRATION
  // This file is stored in the app's documents directory (fixed location).
  final String _localBackupFileName = 'money_mama_local_backup.json';

  // Gets a reference to the local backup file path (for fixed location)
  Future<File> get _localFile async {
    final dir = await getApplicationDocumentsDirectory();
    return File(join(dir.path, _localBackupFileName));
  }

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
    if (_db != null) return; // Prevent re-initialization
    final dir = await getApplicationDocumentsDirectory();
    await dir.create(recursive: true);
    final dbPath = join(dir.path, 'my_expense.db');

    _db = await _dbFactory.openDatabase(dbPath);

    // Refresh the home screen widget after any change to records, budgets,
    // categories or settings (currency, hide amounts).
    void changed(Transaction txn, List<RecordChange> changes) =>
        HomeWidgetSync.schedule();
    _expenseStore.addOnChangesListener(_db!, changed);
    _planStore.addOnChangesListener(_db!, changed);
    _categoryStore.addOnChangesListener(_db!, changed);
    _settingsStore.addOnChangesListener(_db!, changed);

    // Insert defaults only on first run.
    await _insertDefaultCategoriesIfNeeded();
  }

  // A public getter for the database instance, which will initialize if needed.
  Future<Database> get database async {
    if (_db == null) {
      await init();
    }
    return _db!;
  }


  // ====================
  // Expense Methods
  // ====================
  Future<int> addExpense(Map<String, dynamic> data) async {
    final db = await database;
    if (!data.containsKey('date')) {
      data['date'] = DateTime.now().toIso8601String();
    }
    await _updateTotal('totalExpense', (data['amount'] as num).toDouble());
    return await _expenseStore.add(db, data);
  }

  // Future<List<RecordSnapshot<int, Map<String, dynamic>>>> getExpenses() async {
  //   final db = await database;
  //   return await _expenseStore.find(db,
  //       finder: Finder(sortOrders: [
  //         SortOrder('date', false), // latest first
  //       ]));
  // }

  // added  new plan store so comment it fully

  Future<int> updateExpense(int key, Map<String, dynamic> data) async {
    final db = await database;
    final oldData = await _expenseStore.record(key).get(db);
    final oldAmount = (oldData?['amount'] as num?)?.toDouble() ?? 0.0;
    final newAmount = (data['amount'] as num).toDouble();
    await _updateTotal('totalExpense', newAmount - oldAmount);
    await _expenseStore.record(key).update(db, data);
    return key;
  }

  Future<void> deleteExpense(int key) async {
    final db = await database;
    final data = await _expenseStore.record(key).get(db);
    if (data != null) {
      final amount = (data['amount'] as num).toDouble();
      await _updateTotal('totalExpense', -amount);
    }
    await _expenseStore.record(key).delete(db);
  }

  // ====================
  // Income Methods
  // ====================
  Future<int> addIncome(Map<String, dynamic> data) async {
    final db = await database;
    if (!data.containsKey('date')) {
      data['date'] = DateTime.now().toIso8601String();
    }
    await _updateTotal('totalIncome', (data['amount'] as num).toDouble());
    return await _incomeStore.add(db, data);
  }

  Future<List<RecordSnapshot<int, Map<String, dynamic>>>> getIncomes() async {
    final db = await database;
    return await _incomeStore.find(db,
        finder: Finder(sortOrders: [
          SortOrder('date', false), // latest first
        ]));
  }

  Future<int> updateIncome(int key, Map<String, dynamic> data) async {
    final db = await database;
    final oldData = await _incomeStore.record(key).get(db);
    final oldAmount = (oldData?['amount'] as num?)?.toDouble() ?? 0.0;
    final newAmount = (data['amount'] as num).toDouble();
    await _updateTotal('totalIncome', newAmount - oldAmount);
    await _incomeStore.record(key).update(db, data);
    return key;
  }

  Future<void> deleteIncome(int key) async {
    final db = await database;
    final data = await _incomeStore.record(key).get(db);
    if (data != null) {
      final amount = (data['amount'] as num).toDouble();
      await _updateTotal('totalIncome', -amount);
    }
    await _incomeStore.record(key).delete(db);
  }

  /// Moves a record between the income and expense stores when its type is
  /// changed while editing. The two stores number their records separately,
  /// so the record is deleted from one and added to the other in a single
  /// transaction; updating "the same id" in the other store would either do
  /// nothing or overwrite an unrelated record.
  Future<int> moveRecord({
    required int id,
    required String fromType,
    required Map<String, dynamic> data,
  }) async {
    final db = await database;
    final from = fromType == 'Income' ? _incomeStore : _expenseStore;
    final to = fromType == 'Income' ? _expenseStore : _incomeStore;
    final newKey = await db.transaction((txn) async {
      await from.record(id).delete(txn);
      return await to.add(txn, data);
    });
    await _recalculateTotals();
    return newKey;
  }

  // ====================
  // Category Methods
  // ====================

  Future<void> addCategory(Map<String, dynamic> data) async {
    final db = await database;

    // Make sure a 'type' and 'order' are set if they are missing
    data.putIfAbsent('type', () => 'Expense');
    if (!data.containsKey('order')) {
      final categories = await getCategories();
      int newOrder = 0;
      final filtered = categories.where((c) => c['type'] == data['type']);
      if (filtered.isNotEmpty) {
        newOrder = filtered
            .map((c) => c['order'] as int? ?? 0)
            .reduce((a, b) => a > b ? a : b) + 1;
      }
      data['order'] = newOrder;
    }

    // Give every new category its own key. Keying by name made an Income and
    // an Expense category with the same name overwrite each other. Categories
    // created by older builds keep their name keys, which is fine.
    final String key = '${data['type']}_${DateTime.now().microsecondsSinceEpoch}';
    await _categoryStore.record(key).put(db, data);
  }

  /// Whether a category of [type] is already called [name] (ignoring case and
  /// surrounding spaces). [exceptKey] skips one category, for renames.
  Future<bool> categoryNameExists(String name, String type, {String? exceptKey}) async {
    final wanted = name.trim().toLowerCase();
    final categories = await getCategories();
    return categories.any((c) =>
        c['type'] == type &&
        c['id'] != exceptKey &&
        (c['name'] as String? ?? '').trim().toLowerCase() == wanted);
  }

  /// Renames a category and carries the new name over to everything that
  /// refers to it: records store the category name, and budget plans store
  /// it next to the category key.
  Future<void> renameCategory(String key, String newName) async {
    final db = await database;
    await db.transaction((txn) async {
      final category = await _categoryStore.record(key).get(txn);
      if (category == null) return;
      final oldName = category['name'] as String?;
      final type = category['type'] as String? ?? 'Expense';
      await _categoryStore.record(key).update(txn, {'name': newName});
      if (oldName == null || oldName == newName) return;

      final recordStore = type == 'Income' ? _incomeStore : _expenseStore;
      await recordStore.update(
        txn,
        {'category': newName},
        finder: Finder(filter: Filter.equals('category', oldName)),
      );
      await _planStore.update(
        txn,
        {'categoryName': newName},
        finder: Finder(filter: Filter.equals('categoryId', key)),
      );
    });
  }


  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await database;
    final finder = Finder(sortOrders: [SortOrder('order', true)]);
    final records = await _categoryStore.find(db, finder: finder);
    return records.map((r) => {'id': r.key, ...r.value}).toList();
  }

  Future<String> updateCategory(String key, Map<String, dynamic> dataToUpdate) async {
    final db = await database;
    await _categoryStore.record(key).update(db, dataToUpdate);
    return key;
  }

  Future<void> updateCategoryOrders(List<Map<String, dynamic>> categories) async {
    final db = await database;
    await db.transaction((txn) async {
      for (int i = 0; i < categories.length; i++) {
        final category = categories[i];
        if (category['id'] != null) {
          await _categoryStore.record(category['id'] as String).update(txn, {'order': i});
        }
      }
    });
  }

  /// Deletes a category and its budgets in every month. Its records are kept
  /// and still show the category name.
  Future<void> deleteCategory(String key) async {
    final db = await database;
    await db.transaction((txn) async {
      await _categoryStore.record(key).delete(txn);
      await _planStore.delete(
        txn,
        finder: Finder(filter: Filter.equals('categoryId', key)),
      );
    });
  }

  /// How many records and budgets use a category, to warn before deleting it.
  Future<({int records, int budgets})> categoryUsage(String key) async {
    final db = await database;
    final category = await _categoryStore.record(key).get(db);
    if (category == null) return (records: 0, budgets: 0);
    final recordStore = category['type'] == 'Income' ? _incomeStore : _expenseStore;
    final records = await recordStore.count(
      db,
      filter: Filter.equals('category', category['name']),
    );
    final budgets = await _planStore.count(
      db,
      filter: Filter.and([
        Filter.equals('categoryId', key),
        Filter.greaterThan('plannedAmount', 0),
      ]),
    );
    return (records: records, budgets: budgets);
  }

  /// Reset categories: delete all and insert defaults
  Future<void> resetCategories(List<Map<String, dynamic>> defaultCategories) async {
    final db = await database;
    await db.transaction((txn) async {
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
    final db = await database;
    await _settingsStore.record(key).put(db, {'value': value});
  }
  /// Saves the selected theme name.
  Future<void> saveThemeName(String themeName) async {
    await saveSetting('theme', themeName); // 'theme' is the key used in main.dart
  }

  Future<dynamic> getSetting(String key, {dynamic defaultValue}) async {
    final db = await database;
    final record = await _settingsStore.record(key).get(db);
    return record?['value'] ?? defaultValue;
  }

  /// The currency every page displays. Saved under 'currencyCode'; older
  /// builds saved it under 'currency', so that is used as a fallback.
  Future<String> getCurrencyCode() async {
    final code = await getSetting('currencyCode');
    if (code is String && code.isNotEmpty) return code;
    final legacy = await getSetting('currency');
    if (legacy is String && legacy.isNotEmpty) return legacy;
    return 'BDT';
  }

  Future<void> saveCurrencyCode(String code) => saveSetting('currencyCode', code);

  // ====================
  // Total Balances
  // ====================
  Future<void> _updateTotal(String key, double amount) async {
    final currentTotal = await getSetting(key, defaultValue: 0.0);
    final newTotal = (currentTotal as num).toDouble() + amount;
    await saveSetting(key, newTotal);
  }

  // ====================
  // Helpers
  // ====================

  Future<void> _insertDefaultCategoriesIfNeeded() async {
    final db = await database;
    final existing = await _categoryStore.find(db);
    if (existing.isEmpty) {
      // Key by type and name: the defaults include "🏠 Rent" for both Expense
      // and Income, and a name-only key let the Income one replace the other.
      for (var cat in _defaultCategories) {
        await _categoryStore.record('${cat['type']}:${cat['name']}').put(db, cat);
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
    final db = await database;
    await _expenseStore.delete(db);
    await _incomeStore.delete(db);
    await _categoryStore.delete(db);
    await _settingsStore.delete(db);
    await _planStore.delete(db);
    await _recalculateTotals(); // Reset totals to 0.0
  }

  // ====================
  // Backup & Restore Core Logic
  // ====================

  /// Exports all data from the database into a single map.
  Future<Map<String, dynamic>> exportDatabase() async {
    final db = await database;
    final expenses = await _expenseStore.find(db);
    final incomes = await _incomeStore.find(db);
    final categories = await _categoryStore.find(db);
    final settings = await _settingsStore.find(db);
    final plans = await _planStore.find(db);

    return {
      'expenses': expenses.map((e) => {...e.value, 'id': e.key}).toList(),
      'incomes': incomes.map((e) => {...e.value, 'id': e.key}).toList(),
      'categories': categories.map((e) => {...e.value, 'id': e.key}).toList(),
      'settings': settings.map((e) => {...e.value, 'id': e.key}).toList(),
      // Monthly budgets from the Plan page.
      'plans': plans.map((e) => {...e.value, 'id': e.key}).toList(),
    };
  }

  /// Imports data from a map into the database, overwriting existing records.
  /// Throws a [FormatException], changing nothing, if the backup is damaged.
  Future<void> importDatabase(Map<String, dynamic> data) async {
    validateBackup(data);
    final db = await database;

    await db.transaction((txn) async {
      // Clear all stores before restoring
      await _expenseStore.delete(txn);
      await _incomeStore.delete(txn);
      await _categoryStore.delete(txn);
      await _settingsStore.delete(txn);

      // Restore expenses
      final List<Map<String, dynamic>> expenses = (data['expenses'] as List).cast<Map<String, dynamic>>();
      for (var record in expenses) {
        final key = record['id'] as int;
        record.remove('id'); // ID is the key in sembast
        await _expenseStore.record(key).put(txn, record);
      }

      // Restore incomes
      final List<Map<String, dynamic>> incomes = (data['incomes'] as List).cast<Map<String, dynamic>>();
      for (var record in incomes) {
        final key = record['id'] as int;
        record.remove('id');
        await _incomeStore.record(key).put(txn, record);
      }

      // Restore categories
      final List<Map<String, dynamic>> categories = (data['categories'] as List).cast<Map<String, dynamic>>();
      for (var record in categories) {
        final key = record['id'] as String;
        record.remove('id');
        await _categoryStore.record(key).put(txn, record);
      }

      // Restore settings
      final List<Map<String, dynamic>> settings = (data['settings'] as List).cast<Map<String, dynamic>>();
      for (var record in settings) {
        final key = record['id'] as String;
        record.remove('id');
        await _settingsStore.record(key).put(txn, record);
      }

      // Restore budgets. Backups made before budgets were included have no
      // 'plans' entry; leave the current budgets alone in that case.
      if (data['plans'] is List) {
        await _planStore.delete(txn);
        final plans = (data['plans'] as List).cast<Map<String, dynamic>>();
        for (var record in plans) {
          final key = record['id'] as String;
          record.remove('id');
          await _planStore.record(key).put(txn, record);
        }
      }
    });
    // Recalculate totals after import to ensure they are correct
    await _recalculateTotals();
  }

  /// Recalculates total income and expense after a data import or clear.
  Future<void> _recalculateTotals() async {
    final db = await database;
    final allExpenses = await _expenseStore.find(db);
    final allIncomes = await _incomeStore.find(db);

    final totalExpense = allExpenses.fold<double>(
        0, (prev, record) => prev + (record.value['amount'] as num).toDouble());
    final totalIncome = allIncomes.fold<double>(
        0, (prev, record) => prev + (record.value['amount'] as num).toDouble());

    await saveSetting('totalExpense', totalExpense);
    await saveSetting('totalIncome', totalIncome);
  }

  // ====================
  // Local File Integration (Fixed App Location & User-Chosen Location)
  // ====================

  /// **NEW/CRITICAL:** Exports all database data as raw bytes (Uint8List).
  /// This method is required by the `file_picker` package's `saveFile()`
  /// function on mobile platforms for the user-chosen export.
  Future<Uint8List?> getExportDataAsBytes() async {
    try {
      final data = await exportDatabase();
      // Ensure the JSON is encoded as a string first
      final jsonContent = json.encode(data);
      // Convert the string to UTF-8 bytes
      return Uint8List.fromList(utf8.encode(jsonContent));
    } catch (e) {
      print('Error encoding data for byte export: $e');
      return null;
    }
  }

  /// Backs up database to a local file in the app's documents directory (fixed location).
  Future<String?> backupToLocalFile() async {
    try {
      // 1. Get data as bytes (using the new method)
      final dataBytes = await getExportDataAsBytes();
      if (dataBytes == null) return null;

      // 2. Write the bytes to the fixed local file
      final file = await _localFile;
      await file.writeAsBytes(dataBytes, flush: true);

      return file.path;
    } catch (e) {
      print('Error during fixed local backup: $e');
      return null;
    }
  }

  /// Restores database from a local file in the app's documents directory (fixed location).
  Future<bool> restoreFromLocalFile() async {
    try {
      final file = await _localFile;
      if (!await file.exists()) {
        print('Local backup file not found at expected location.');
        return false;
      }

      // 1. Read file content
      final jsonContent = await file.readAsString();

      // 2. Deserialize JSON
      final Map<String, dynamic> data = json.decode(jsonContent) as Map<String, dynamic>;

      // 3. Import data into database
      await importDatabase(data);

      return true;
    } on FormatException catch (e) {
      print('Error parsing fixed local backup JSON: $e');
      return false;
    } catch (e) {
      print('Error during fixed local restore: $e');
      return false;
    }
  }

  /// Exports database to a specific file path provided by the user/UI.
  Future<String?> exportToSpecificFile(String filePath) async {
    try {
      if (filePath.isEmpty) return null;

      final dataBytes = await getExportDataAsBytes();
      if (dataBytes == null) return null;

      final file = File(filePath);
      await file.writeAsBytes(dataBytes, flush: true);

      print('Database exported to: $filePath');
      return filePath;
    } catch (e) {
      print('Error during specific file export: $e');
      return null;
    }
  }

  /// Imports database from a specific file path provided by the user/UI (NEW).
  /// This allows the user to select any file for 'Open File' functionality.
  Future<bool> importFromSpecificFile(String filePath) async {
    try {
      if (filePath.isEmpty) {
        print('Error: File path cannot be empty for import.');
        return false;
      }

      final file = File(filePath);
      if (!await file.exists()) {
        print('Specified backup file not found at path: $filePath');
        return false;
      }

      // 1. Read file content
      final jsonContent = await file.readAsString();

      // 2. Deserialize JSON
      final Map<String, dynamic> data = json.decode(jsonContent) as Map<String, dynamic>;

      // 3. Import data into database (clears old data first)
      await importDatabase(data);

      return true;
    } on FormatException catch (e) {
      print('Error parsing backup JSON from specific file: $e');
      return false;
    } catch (e) {
      print('Error during specific file import: $e');
      return false;
    }
  }


  // ==================
  // Stores for planning
  // ==================
  final _planStore = stringMapStoreFactory.store('plans');

  Future<List<Map<String, dynamic>>> getPlans(String monthYear) async {
    final db = await database;
    final finder = Finder(filter: Filter.equals('monthYear', monthYear));
    final records = await _planStore.find(db, finder: finder);
    return records.map((r) => r.value).toList();
  }

  Future<void> savePlan(Map<String, dynamic> data) async {
    final db = await database;
    // Create a unique key for the plan: month_categoryID
    final key = '${data['monthYear']}_${data['categoryId']}';
    await _planStore.record(key).put(db, data);
  }

  Future<List<Map<String, dynamic>>> getExpenseCategories() async {
    final db = await database;
    final finder = Finder(
      filter: Filter.equals('type', 'Expense'),
      sortOrders: [SortOrder('order', true)],
    );
    final records = await _categoryStore.find(db, finder: finder);
    return records.map((r) => {'id': r.key, ...r.value}).toList();
  }

  // Add this to your existing getExpenses method to support filtering by month
  Future<List<RecordSnapshot<int, Map<String, dynamic>>>> getExpenses({String? monthYear}) async {
    final db = await database;
    final Finder finder;

    if (monthYear != null) {
      // Assuming 'date' is stored in ISO8601 format (yyyy-MM-dd...)
      finder = Finder(
        filter: Filter.custom((record) {
          final date = record['date'] as String;
          return date.startsWith(monthYear);
        }),
        sortOrders: [SortOrder('date', false)],
      );
    } else {
      finder = Finder(sortOrders: [SortOrder('date', false)]);
    }

    return await _expenseStore.find(db, finder: finder);
  }
}
