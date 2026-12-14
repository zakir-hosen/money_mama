/// Checks a decoded backup before anything in the app is replaced.
///
/// Throws a [FormatException] naming the first problem. One bad record is
/// enough to refuse the file: the pages can't show a record without a valid
/// amount and date, so importing it would leave them blank.
void validateBackup(Object? backup) {
  if (backup is! Map) {
    throw const FormatException('Not a Money Mama backup');
  }

  for (final store in const ['expenses', 'incomes']) {
    _checkAll(backup, store, (r) {
      _require(r['id'] is int, 'id');
      _require(_isAmount(r['amount']), 'amount');
      _require(_isDate(r['date']), 'date');
      // The category is optional, so it may be null.
      _require(r['category'] is String?, 'category');
      _require(r['note'] is String?, 'note');
    });
  }
  _checkAll(backup, 'categories', (r) {
    _require(r['id'] is String, 'id');
    _require(r['name'] is String, 'name');
    _require(r['type'] is String?, 'type');
    _require(r['order'] is num?, 'order');
  });
  _checkAll(backup, 'settings', (r) {
    _require(r['id'] is String, 'id');
    if (const ['theme', 'currency', 'currencyCode'].contains(r['id'])) {
      _require(r['value'] is String?, 'value');
    }
  });
  // Backups made before budgets were included have no 'plans'.
  if (backup['plans'] != null) {
    _checkAll(backup, 'plans', (r) {
      _require(r['id'] is String, 'id');
      _require(r['monthYear'] is String, 'monthYear');
      _require(r['categoryId'] is String, 'categoryId');
      _require(_isAmount(r['plannedAmount']), 'plannedAmount');
    });
  }
}

void _checkAll(Map backup, String store, void Function(Map) check) {
  final records = backup[store];
  if (records is! List) throw FormatException('"$store" is missing');
  for (var i = 0; i < records.length; i++) {
    final record = records[i];
    try {
      _require(record is Map, 'record');
      check(record as Map);
    } on FormatException catch (e) {
      throw FormatException('$store, record ${i + 1}: ${e.message}');
    }
  }
}

void _require(bool ok, String field) {
  if (!ok) throw FormatException('bad or missing $field');
}

bool _isAmount(Object? value) => value is num && value.isFinite;

// Pages filter by the leading "yyyy-MM", so the date must start that way.
final RegExp _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}');
bool _isDate(Object? value) =>
    value is String &&
    _isoDate.hasMatch(value) &&
    DateTime.tryParse(value) != null;
