import 'package:flutter/material.dart';

import 'package:intl/intl.dart';

import 'auto_backup.dart';
import 'main.dart' show themeNotifier;
import 'sembast_helper.dart';
import 'theme_manager.dart' show moneyMamaThemeKey;
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({super.key});

  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends State<BackupRestorePage> {
  // Use the SembastHelper singleton instance
  final SembastHelper _sembastHelper = SembastHelper.instance;
  // Automatic Local Backup states (Fixed App Location)
  bool _isAutoLocalBackingUp = false;
  bool _isAutoLocalRestoring = false;

  // User-Specific File Backup states (Chosen File Path)
  bool _isExportingSpecific = false;
  bool _isImportingSpecific = false;

  // Daily automatic backup to Download/Money Mama.
  bool _autoBackupOn = true;
  bool _isBackingUpNow = false;

  @override
  void initState() {
    super.initState();
    AutoBackup.load();
    _sembastHelper.getSetting(autoBackupKey, defaultValue: true).then((value) {
      if (mounted) setState(() => _autoBackupOn = value != false);
    });
  }

  Future<void> _setAutoBackup(bool on) async {
    setState(() => _autoBackupOn = on);
    await _sembastHelper.saveSetting(autoBackupKey, on);
    // Turning it on makes today's backup straight away if one is due.
    if (on) await AutoBackup.runIfDue();
  }

  Future<void> _backupNow() async {
    setState(() => _isBackingUpNow = true);
    final ok = await AutoBackup.backupNow();
    if (!mounted) return;
    setState(() => _isBackingUpNow = false);
    _showSnackBar(
        ok
            ? 'Backup saved to Download/Money Mama.'
            : 'Backup failed. Check that the phone has free space.',
        isError: !ok);
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        // Use theme error color or primary color for status
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Asks before a restore, which replaces every record, category, budget
  /// and setting on this phone with the contents of the backup.
  Future<bool> _confirmRestore() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace all data?'),
        content: const Text(
          'Restoring replaces all records, categories, budgets and settings on this phone '
          'with the backup. Anything added since the backup was made will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Replace data'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// After a restore, apply the restored theme straight away.
  Future<void> _applyRestoredSettings() async {
    themeNotifier.value = await _sembastHelper.getSetting(
      'theme',
      defaultValue: moneyMamaThemeKey,
    );
  }

  // ===========================================================================
  // Automatic Local (App-Managed) Backup Methods
  // ===========================================================================

  /// Backs up to the fixed, app-managed local location.
  Future<void> _backupDataToAutoLocal() async {
    if (_isAutoLocalBackingUp) return;
    setState(() => _isAutoLocalBackingUp = true);

    try {
      final filePath = await _sembastHelper.backupToLocalFile();
      if (filePath != null) {
        _showSnackBar('Backup saved inside the app.');
      } else {
        _showSnackBar('Saving the backup inside the app failed.',
            isError: true);
      }
    } catch (e) {
      _showSnackBar('An unexpected error occurred: ${e.toString()}',
          isError: true);
    } finally {
      if (mounted) {
        setState(() => _isAutoLocalBackingUp = false);
      }
    }
  }

  /// Restores from the fixed, app-managed local location.
  Future<void> _restoreDataFromAutoLocal() async {
    if (_isAutoLocalRestoring) return;
    if (!await _confirmRestore()) return;
    setState(() => _isAutoLocalRestoring = true);

    try {
      final success = await _sembastHelper.restoreFromLocalFile();
      if (success) {
        await _applyRestoredSettings();
        _showSnackBar('Data restored from the backup inside the app.');
      } else {
        _showSnackBar(
            'Restore failed: the backup inside the app was not found or is damaged. Your data was not changed.',
            isError: true);
      }
    } catch (e) {
      _showSnackBar('An unexpected error occurred: ${e.toString()}',
          isError: true);
    } finally {
      if (mounted) {
        setState(() => _isAutoLocalRestoring = false);
      }
    }
  }

  // ===========================================================================
  // User-Specified File Backup/Restore Methods
  // ===========================================================================

  /// Handles the 'Save As' functionality using the platform file picker.
  Future<void> _exportDataToUserChosenFile() async {
    if (_isExportingSpecific) return;
    setState(() => _isExportingSpecific = true);

    try {
      // 1. GENERATE DATA BYTES FIRST.
      final Uint8List? dataBytes = await _sembastHelper.getExportDataAsBytes();

      if (dataBytes == null || dataBytes.isEmpty) {
        _showSnackBar('Export failed. No data to save or helper error.',
            isError: true);
        return;
      }

      // 2. Use FilePicker.platform.saveFile() and pass the bytes.
      final String? resultPath = await FilePicker.platform.saveFile(
        fileName: 'MoneyMama_Export_${DateTime.now().year}.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: dataBytes, // PASS THE RAW BYTES HERE
      );

      if (resultPath == null) {
        _showSnackBar('Export cancelled by user.', isError: true);
        return; // User cancelled the save dialog
      }

      // The file is already saved by FilePicker at this point.
      _showSnackBar('Data exported successfully to: $resultPath');
    } catch (e) {
      _showSnackBar('Error during file export: ${e.toString()}', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isExportingSpecific = false);
      }
    }
  }

  /// Handles the 'Restore From' functionality using the platform file picker.
  Future<void> _importDataFromUserChosenFile() async {
    if (_isImportingSpecific) return;
    if (!await _confirmRestore()) return;
    setState(() => _isImportingSpecific = true);

    try {
      // Use FilePicker to open a file selection dialog.
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        allowMultiple: false,
      );

      // Check if a file was actually selected
      if (result == null || result.files.single.path == null) {
        _showSnackBar('Import cancelled or no file selected.', isError: true);
        return;
      }

      final String filePath = result.files.single.path!;

      // Pass the user-selected file path to the Sembast helper
      final success = await _sembastHelper.importFromSpecificFile(filePath);

      if (success) {
        await _applyRestoredSettings();
        _showSnackBar('Data restored from the chosen file.');
      } else {
        _showSnackBar(
            'Restore failed: this file is damaged or is not a Money Mama backup. Your data was not changed.',
            isError: true);
      }
    } catch (e) {
      _showSnackBar('Error during file import: ${e.toString()}', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isImportingSpecific = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Disable all buttons if any operation is running
    final isBusy = _isAutoLocalBackingUp ||
        _isAutoLocalRestoring ||
        _isExportingSpecific ||
        _isImportingSpecific ||
        _isBackingUpNow;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Backup & Restore'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // CARD 0: Daily automatic backup to Download/Money Mama.
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Daily Automatic Backup',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                    value: _autoBackupOn,
                    onChanged: isBusy ? null : _setAutoBackup,
                  ),
                  Text(
                    'Once a day, when you open the app and something has changed, '
                    'a backup is saved to Download/Money Mama. The newest '
                    '$autoBackupsKept are kept, and they stay even if the app is '
                    'uninstalled. To restore one, use "Import from Chosen File".',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedBuilder(
                    animation: Listenable.merge(
                        [AutoBackup.lastBackup, AutoBackup.lastFailed]),
                    builder: (context, _) {
                      final last = AutoBackup.lastBackup.value;
                      final failed = AutoBackup.lastFailed.value;
                      return Text(
                        failed
                            ? 'The last backup failed.'
                            : last == null
                                ? 'No backup saved yet.'
                                : 'Last backup: ${DateFormat('MMM d, yyyy, h:mm a').format(last)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: failed ? colorScheme.error : null,
                            ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: _isBackingUpNow
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: colorScheme.onPrimary),
                          )
                        : Icon(Icons.backup, color: colorScheme.onPrimary),
                    label:
                        Text(_isBackingUpNow ? 'Backing Up...' : 'Back Up Now'),
                    onPressed: isBusy ? null : _backupNow,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: colorScheme.onPrimary,
                      backgroundColor: colorScheme.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 4,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // CARD 1: User-Specified File Backup/Restore (MANUAL SAVE AS / RESTORE FROM)
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Manual "Save As" / "Restore From"',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colorScheme
                          .tertiary, // Tertiary for manual file actions
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Allows you to use a platform file picker to save/load data to any location on your device.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: _isExportingSpecific
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: colorScheme.onTertiary),
                          )
                        : Icon(Icons.file_upload,
                            color: colorScheme.onTertiary),
                    label: Text(_isExportingSpecific
                        ? 'Exporting File...'
                        : 'Export to Chosen File (Save As)'),
                    onPressed: isBusy ? null : _exportDataToUserChosenFile,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: colorScheme.onTertiary,
                      backgroundColor:
                          colorScheme.tertiary, // Tertiary for main export
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: _isImportingSpecific
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.onTertiaryContainer),
                          )
                        : Icon(Icons.file_download,
                            color: colorScheme.onTertiaryContainer),
                    label: Text(_isImportingSpecific
                        ? 'Importing File...'
                        : 'Import from Chosen File (Restore From)'),
                    onPressed: isBusy ? null : _importDataFromUserChosenFile,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: colorScheme.onTertiaryContainer,
                      backgroundColor: colorScheme
                          .tertiaryContainer, // Tertiary Container for secondary action
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // CARD 2: Backup inside the app's private folder.
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Backup Inside the App',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colorScheme
                          .secondary, // Secondary for auto local actions
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Keeps one copy in the app\'s private folder. It is deleted if the app is uninstalled.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: _isAutoLocalBackingUp
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: colorScheme.onSecondary),
                          )
                        : Icon(Icons.save, color: colorScheme.onSecondary),
                    label: Text(_isAutoLocalBackingUp
                        ? 'Saving...'
                        : 'Save Backup Inside App'),
                    onPressed: isBusy ? null : _backupDataToAutoLocal,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: colorScheme.onSecondary,
                      backgroundColor:
                          colorScheme.secondary, // Secondary for main backup
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: _isAutoLocalRestoring
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.onSecondaryContainer),
                          )
                        : Icon(Icons.folder_open,
                            color: colorScheme.onSecondaryContainer),
                    label: Text(_isAutoLocalRestoring
                        ? 'Restoring...'
                        : 'Restore Backup From App'),
                    onPressed: isBusy ? null : _restoreDataFromAutoLocal,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: colorScheme.onSecondaryContainer,
                      backgroundColor: colorScheme
                          .secondaryContainer, // Secondary Container for secondary action
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
