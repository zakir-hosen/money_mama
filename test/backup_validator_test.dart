import 'package:flutter_test/flutter_test.dart';
import 'package:money_mama/backup_validator.dart';

Map<String, dynamic> backup({Map<String, dynamic> expense = const {}}) => {
      'expenses': [
        {
          'id': 1,
          'amount': 50.0,
          'category': 'Food',
          'note': '',
          'date': '2026-12-14T10:00:00.000',
          ...expense,
        }
      ],
      'incomes': [],
      'categories': [
        {'id': 'Food', 'name': 'Food', 'type': 'Expense', 'order': 0}
      ],
      'settings': [
        {'id': 'theme', 'value': 'moneyMama'}
      ],
      'plans': [
        {
          'id': '2026-12_Food',
          'monthYear': '2026-12',
          'categoryId': 'Food',
          'plannedAmount': 100.0,
        }
      ],
    };

void main() {
  const refused = throwsFormatException;

  test('accepts a complete backup', () => validateBackup(backup()));
  test('accepts older backups without budgets',
      () => validateBackup(backup()..remove('plans')));
  test('accepts records without a category',
      () => validateBackup(backup(expense: {'category': null})));

  test('refuses files that are not a backup', () {
    expect(() => validateBackup([]), refused);
    expect(() => validateBackup({'foo': 1}), refused);
    expect(() => validateBackup(backup()..remove('settings')), refused);
  });
  test('refuses a bad amount', () {
    expect(() => validateBackup(backup(expense: {'amount': null})), refused);
    expect(() => validateBackup(backup(expense: {'amount': '50'})), refused);
  });
  test('refuses a bad date', () {
    for (final date in [null, 'yesterday', '20261214', '2026-99-99x']) {
      expect(() => validateBackup(backup(expense: {'date': date})), refused,
          reason: '$date');
    }
  });
  test('refuses a bad budget', () {
    final b = backup();
    (b['plans'] as List).first.remove('plannedAmount');
    expect(() => validateBackup(b), refused);
  });
}
