import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' show join;
import 'package:path_provider/path_provider.dart';

import 'sembast_helper.dart';

/// Setting: back up automatically (on unless turned off).
const String autoBackupKey = 'autoBackup';

/// How many automatic backups are kept in Download/Money Mama.
const int autoBackupsKept = 7;

const String _prefix = 'MoneyMama_Auto_';

/// Whether an automatic backup is due: at most once a calendar day, and only
/// when the data changed since the last one.
@visibleForTesting
bool backupIsDue({
  required DateTime now,
  required DateTime? lastBackup,
  required bool dataChanged,
}) {
  if (!dataChanged) return false;
  if (lastBackup == null) return true;
  return now.year != lastBackup.year ||
      now.month != lastBackup.month ||
      now.day != lastBackup.day;
}

/// A short fingerprint of the backup contents (FNV-1a), to tell whether the
/// data changed. Unlike String.hashCode it's the same on every run.
@visibleForTesting
String fingerprint(List<int> bytes) {
  var hash = 0xcbf29ce484222325;
  for (final b in bytes) {
    hash ^= b;
    hash = (hash * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
  }
  return hash.toRadixString(16);
}

/// Saves a backup to Download/Money Mama once a day when the app is opened,
/// if anything changed. That folder is kept when the app is uninstalled, so
/// the data can be restored from it with "Import from Chosen File".
class AutoBackup {
  AutoBackup._();

  static const _channel = MethodChannel('money_mama/downloads');

  /// When the last backup (automatic or "Back up now") was saved.
  static final ValueNotifier<DateTime?> lastBackup = ValueNotifier(null);

  /// Set when the last attempt failed, so the Backup page can say so.
  static final ValueNotifier<bool> lastFailed = ValueNotifier(false);

  static bool _running = false;

  /// The time and fingerprint of the last backup are kept outside the
  /// database, so restoring a backup doesn't bring back old values.
  static Future<File> get _stateFile async =>
      File(join((await getApplicationDocumentsDirectory()).path,
          'auto_backup_state.json'));

  static Future<Map<String, dynamic>> _readState() async {
    try {
      final file = await _stateFile;
      if (await file.exists()) {
        return json.decode(await file.readAsString()) as Map<String, dynamic>;
      }
    } catch (_) {}
    return {};
  }

  /// Loads the last backup time for the Backup page.
  static Future<void> load() async {
    final time = (await _readState())['time'];
    lastBackup.value = time is String ? DateTime.tryParse(time) : null;
  }

  /// Called when the app starts or comes back; backs up if one is due.
  static Future<void> runIfDue() async {
    final enabled = await SembastHelper.instance
            .getSetting(autoBackupKey, defaultValue: true) !=
        false;
    if (enabled) await _backup(force: false);
  }

  /// Backs up now, whether or not one is due. Returns false if it failed.
  static Future<bool> backupNow() => _backup(force: true);

  static Future<bool> _backup({required bool force}) async {
    if (_running) return false;
    _running = true;
    try {
      final bytes = await SembastHelper.instance.getExportDataAsBytes();
      if (bytes == null) throw Exception('export failed');
      final state = await _readState();
      final last = DateTime.tryParse(state['time'] as String? ?? '');
      final hash = fingerprint(bytes);
      final now = DateTime.now();
      if (!force &&
          !backupIsDue(
              now: now, lastBackup: last, dataChanged: hash != state['hash'])) {
        return true;
      }

      final name =
          '$_prefix${DateFormat('yyyy-MM-dd_HHmmss').format(now)}.json';
      final saved = await _channel
          .invokeMethod<bool>('save', {'name': name, 'bytes': bytes});
      if (saved != true) throw Exception('could not save to Downloads');
      await _channel
          .invokeMethod('prune', {'prefix': _prefix, 'keep': autoBackupsKept});

      await (await _stateFile).writeAsString(
          json.encode({'time': now.toIso8601String(), 'hash': hash}));
      lastBackup.value = now;
      lastFailed.value = false;
      return true;
    } catch (e) {
      debugPrint('Automatic backup failed: $e');
      lastFailed.value = true;
      return false;
    } finally {
      _running = false;
    }
  }
}
