import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:money_mama/auto_backup.dart';

void main() {
  final now = DateTime(2026, 12, 15, 9);

  test('first backup is due when there is data', () {
    expect(backupIsDue(now: now, lastBackup: null, dataChanged: true), isTrue);
  });
  test('at most once a day', () {
    expect(
        backupIsDue(
            now: now, lastBackup: DateTime(2026, 12, 15, 1), dataChanged: true),
        isFalse);
    expect(
        backupIsDue(
            now: now,
            lastBackup: DateTime(2026, 12, 14, 23, 59),
            dataChanged: true),
        isTrue);
  });
  test('not when nothing changed', () {
    expect(
        backupIsDue(
            now: now, lastBackup: DateTime(2026, 11, 1), dataChanged: false),
        isFalse);
  });
  test('fingerprint is stable and notices changes', () {
    final a = utf8.encode('{"expenses":[1]}');
    expect(fingerprint(a), fingerprint(utf8.encode('{"expenses":[1]}')));
    expect(fingerprint(a), isNot(fingerprint(utf8.encode('{"expenses":[2]}'))));
  });
}
