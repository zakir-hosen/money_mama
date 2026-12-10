import 'package:flutter/material.dart';

import 'sembast_helper.dart';
import 'google_drive_api_service.dart';
import 'scheduled_backup_service.dart'; // Import for scheduling logic
import 'dart:io'; // Import for File operations
import 'dart:typed_data'; // NEW: Required for Uint8List (raw file bytes)
import 'package:path_provider/path_provider.dart'; // Required for getApplicationDocumentsDirectory/getTemporaryDirectory
import 'package:path/path.dart' as p; // Required for join - ADDED PREFIX 'as p'
import 'package:file_picker/file_picker.dart'; // NEW: For showing platform dialogs

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({super.key});

  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}


class _BackupRestorePageState extends State<BackupRestorePage> {
  // Use the SembastHelper singleton instance
  final SembastHelper _sembastHelper = SembastHelper.instance;
  final GoogleDriveService _driveService = GoogleDriveService.instance;

  // Google Drive states
  bool _isBackingUp = false;
  bool _isRestoring = false;

  // Automatic Local Backup states (Fixed App Location)
  bool _isAutoLocalBackingUp = false;
  bool _isAutoLocalRestoring = false;

  // User-Specific File Backup states (Chosen File Path)
  bool _isExportingSpecific = false;
  bool _isImportingSpecific = false;

  // Scheduling states
  bool _isScheduleEnabled = false;
  String _scheduleFrequency = 'Weekly'; // Default frequency

  // Options for the dropdown
  final List<String> _frequencies = ['Daily', 'Weekly', 'Monthly'];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    // Load schedule settings from Sembast
    final isEnabled = await _sembastHelper.getSetting(
      'scheduledBackupEnabled',
      defaultValue: 'false',
    ) == 'true';
    final frequency = await _sembastHelper.getSetting(
      'scheduledBackupFrequency',
      defaultValue: 'Weekly',
    );

    setState(() {
      _isScheduleEnabled = isEnabled;
      _scheduleFrequency = frequency;
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        // Use theme error color or primary color for status
        backgroundColor: isError ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ===========================================================================
  // Google Drive Methods
  // ===========================================================================

  /// Initiates the backup process using the SembastHelper method.
  Future<void> _backupDataToDrive() async {
    if (_isBackingUp) return;

    setState(() {
      _isBackingUp = true;
    });

    try {
      // Explicitly pass isScheduled: false for manual backup.
      final success = await _sembastHelper.backupToGoogleDrive(isScheduled: false);

      if (success) {
        _showSnackBar('Backup to Google Drive successful!');
      } else {
        // Updated message to guide the user specifically toward permission granting
        _showSnackBar('Backup failed. You must grant the app permission to access Google Drive App Data.', isError: true);
      }
    } catch (e) {
      _showSnackBar('An unexpected error occurred during backup: ${e.toString()}', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isBackingUp = false;
        });
      }
    }
  }

  /// Initiates the restore process using the SembastHelper method.
  Future<void> _restoreDataFromDrive() async {
    if (_isRestoring) return;

    setState(() {
      _isRestoring = true;
    });

    try {
      final success = await _sembastHelper.restoreFromGoogleDrive();

      if (success) {
        _showSnackBar('Restore from Google Drive successful! Restart app to fully reflect changes.');
      } else {
        _showSnackBar('Restore failed. Could not load backup data.', isError: true);
      }
    } catch (e) {
      _showSnackBar('An unexpected error occurred during restore: ${e.toString()}', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isRestoring = false;
        });
      }
    }
  }

  /// Signs the user out of Google Drive service.
  Future<void> _signOutGoogleDrive() async {
    try {
      await _driveService.signOut();
      _showSnackBar('Successfully signed out of Google Drive service.');
      // After sign out, we should disable scheduled backup
      if (_isScheduleEnabled) {
        _toggleSchedule(false);
      }
    } catch (e) {
      _showSnackBar('Error signing out: ${e.toString()}', isError: true);
    }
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
        _showSnackBar('Automatic Backup saved to app-managed location: $filePath');
      } else {
        _showSnackBar('Automatic local backup failed.', isError: true);
      }
    } catch (e) {
      _showSnackBar('An unexpected error occurred: ${e.toString()}', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isAutoLocalBackingUp = false);
      }
    }
  }

  /// Restores from the fixed, app-managed local location.
  Future<void> _restoreDataFromAutoLocal() async {
    if (_isAutoLocalRestoring) return;
    setState(() => _isAutoLocalRestoring = true);

    try {
      final success = await _sembastHelper.restoreFromLocalFile();
      if (success) {
        _showSnackBar('Restore successful from automatic local file! Restart app.');
      } else {
        _showSnackBar('Automatic local restore failed. Backup file not found.', isError: true);
      }
    } catch (e) {
      _showSnackBar('An unexpected error occurred: ${e.toString()}', isError: true);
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
        _showSnackBar('Export failed. No data to save or helper error.', isError: true);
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
        _showSnackBar('Restore from user-chosen file successful! Restart app.');
      } else {
        _showSnackBar('Restore from file failed. Check file format.', isError: true);
      }

    } catch (e) {
      _showSnackBar('Error during file import: ${e.toString()}', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isImportingSpecific = false);
      }
    }
  }


  // ===========================================================================
  // Schedule Methods
  // ===========================================================================

  /// Toggles the scheduled backup setting and registers/cancels the Workmanager task.
  void _toggleSchedule(bool isEnabled) async {
    setState(() {
      _isScheduleEnabled = isEnabled;
    });

    await _sembastHelper.saveSetting('scheduledBackupEnabled', isEnabled.toString());

    // Register or cancel the background task using the dedicated service
    await ScheduledBackupService.updateSchedule(isEnabled, _scheduleFrequency);

    _showSnackBar(isEnabled ? 'Scheduled backup enabled.' : 'Scheduled backup disabled.');
  }

  /// Updates the backup frequency and re-registers the Workmanager task.
  void _changeFrequency(String? newFrequency) async {
    if (newFrequency == null || newFrequency == _scheduleFrequency) return;

    setState(() {
      _scheduleFrequency = newFrequency;
    });

    await _sembastHelper.saveSetting('scheduledBackupFrequency', newFrequency);

    // If scheduling is active, update the registration
    if (_isScheduleEnabled) {
      await ScheduledBackupService.updateSchedule(true, newFrequency);
    }

    _showSnackBar('Backup frequency set to $newFrequency.');
  }


  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Disable all buttons if any operation is running
    final isBusy = _isBackingUp || _isRestoring ||
        _isAutoLocalBackingUp || _isAutoLocalRestoring ||
        _isExportingSpecific || _isImportingSpecific;

    // final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Backup & Restore'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // CARD 1: User-Specified File Backup/Restore (MANUAL SAVE AS / RESTORE FROM)
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                      color: colorScheme.tertiary, // Tertiary for manual file actions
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
                      child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.onTertiary),
                    )
                        : Icon(Icons.file_upload, color: colorScheme.onTertiary),
                    label: Text(_isExportingSpecific ? 'Exporting File...' : 'Export to Chosen File (Save As)'),
                    onPressed: isBusy ? null : _exportDataToUserChosenFile,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: colorScheme.onTertiary,
                      backgroundColor: colorScheme.tertiary, // Tertiary for main export
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                      child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.onTertiaryContainer),
                    )
                        : Icon(Icons.file_download, color: colorScheme.onTertiaryContainer),
                    label: Text(_isImportingSpecific ? 'Importing File...' : 'Import from Chosen File (Restore From)'),
                    onPressed: isBusy ? null : _importDataFromUserChosenFile,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: colorScheme.onTertiaryContainer,
                      backgroundColor: colorScheme.tertiaryContainer, // Tertiary Container for secondary action
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // CARD 2: Automatic App-Managed Local Backup/Restore (FIXED LOCATION)
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Automatic App-Managed Local Backup',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.secondary, // Secondary for auto local actions
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Saves data to a hidden, fixed location within the app\'s private documents folder.',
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
                      child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.onSecondary),
                    )
                        : Icon(Icons.save, color: colorScheme.onSecondary),
                    label: Text(_isAutoLocalBackingUp ? 'Saving Locally...' : 'Automatic Local Backup'),
                    onPressed: isBusy ? null : _backupDataToAutoLocal,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: colorScheme.onSecondary,
                      backgroundColor: colorScheme.secondary, // Secondary for main backup
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                      child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.onSecondaryContainer),
                    )
                        : Icon(Icons.folder_open, color: colorScheme.onSecondaryContainer),
                    label: Text(_isAutoLocalRestoring ? 'Loading Local Data...' : 'Restore from Automatic Local File'),
                    onPressed: isBusy ? null : _restoreDataFromAutoLocal,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: colorScheme.onSecondaryContainer,
                      backgroundColor: colorScheme.secondaryContainer, // Secondary Container for secondary action
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // // CARD 3: Manual Drive Backup (CLOUD)
          // Card(
          //   elevation: 4,
          //   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          //   child: Padding(
          //     padding: const EdgeInsets.all(16.0),
          //     child: Column(
          //       crossAxisAlignment: CrossAxisAlignment.stretch,
          //       children: [
          //         Text(
          //           'Backup to Google Drive',
          //           style: TextStyle(
          //             fontSize: 18,
          //             fontWeight: FontWeight.bold,
          //             color: colorScheme.primary, // Primary for cloud actions
          //           ),
          //         ),
          //         const SizedBox(height: 8),
          //         Text(
          //           'Requires Google Cloud configuration (SHA-1 key) to work.',
          //           style: Theme.of(context).textTheme.bodySmall?.copyWith(
          //             color: colorScheme.error, // Use theme error color
          //           ),
          //         ),
          //         const SizedBox(height: 16),
          //         ElevatedButton.icon(
          //           icon: _isBackingUp
          //               ? SizedBox(
          //             width: 20,
          //             height: 20,
          //             child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.onPrimary),
          //           )
          //               : Icon(Icons.cloud_upload, color: colorScheme.onPrimary),
          //           label: Text(_isBackingUp ? 'Backing Up...' : 'Backup to Drive'),
          //           onPressed: isBusy ? null : _backupDataToDrive,
          //           style: ElevatedButton.styleFrom(
          //             foregroundColor: colorScheme.onPrimary,
          //             backgroundColor: colorScheme.primary, // Primary for main backup
          //             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          //             padding: const EdgeInsets.symmetric(vertical: 12),
          //             elevation: 4,
          //           ),
          //         ),
          //         const SizedBox(height: 12),
          //         ElevatedButton.icon(
          //           icon: _isRestoring
          //               ? SizedBox(
          //             width: 20,
          //             height: 20,
          //             child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.onPrimaryContainer),
          //           )
          //               : Icon(Icons.cloud_download, color: colorScheme.onPrimaryContainer),
          //           label: Text(_isRestoring ? 'Restoring...' : 'Restore from Drive'),
          //           onPressed: isBusy ? null : _restoreDataFromDrive,
          //           style: ElevatedButton.styleFrom(
          //             foregroundColor: colorScheme.onPrimaryContainer,
          //             backgroundColor: colorScheme.primaryContainer, // Primary Container for secondary action
          //             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          //             padding: const EdgeInsets.symmetric(vertical: 12),
          //             elevation: 2,
          //           ),
          //         ),
          //         const SizedBox(height: 16),
          //         ElevatedButton.icon(
          //           icon: Icon(Icons.logout, color: colorScheme.error),
          //           label: Text('Sign Out of Google Drive', style: TextStyle(color: colorScheme.error)),
          //           onPressed: isBusy ? null : _signOutGoogleDrive,
          //           style: ElevatedButton.styleFrom(
          //             backgroundColor: colorScheme.surface, // Background for contrast
          //             side: BorderSide(color: colorScheme.error), // Error border for warning
          //             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          //             padding: const EdgeInsets.symmetric(vertical: 12),
          //             elevation: 0,
          //           ),
          //         ),
          //       ],
          //     ),
          //   ),
          // ),
          //
          // const SizedBox(height: 24),
          //
          // // CARD 4: Scheduled Backup Settings (Drive only)
          // Card(
          //   elevation: 4,
          //   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          //   child: Padding(
          //     padding: const EdgeInsets.all(16.0),
          //     child: Column(
          //       crossAxisAlignment: CrossAxisAlignment.stretch,
          //       children: [
          //         Row(
          //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
          //           children: [
          //             Text(
          //               'Scheduled Drive Backup',
          //               style: TextStyle(
          //                 fontSize: 18,
          //                 fontWeight: FontWeight.bold,
          //                 color: colorScheme.primary, // Primary for schedule settings
          //               ),
          //             ),
          //             Switch(
          //               value: _isScheduleEnabled,
          //               onChanged: (val) => isBusy ? null : _toggleSchedule(val),
          //               activeColor: colorScheme.primary, // Primary color for active switch
          //             ),
          //           ],
          //         ),
          //         const SizedBox(height: 8),
          //         Text(
          //           'Automatically backup your data to Google Drive in the background (requires Drive setup).',
          //           style: Theme.of(context).textTheme.bodySmall?.copyWith(
          //             color: colorScheme.onSurfaceVariant,
          //           ),
          //         ),
          //         const SizedBox(height: 16),
          //         Row(
          //           children: [
          //             Text(
          //               'Frequency:',
          //               style: TextStyle(
          //                 fontSize: 16,
          //                 fontWeight: FontWeight.w500,
          //                 color: colorScheme.onSurface,
          //               ),
          //             ),
          //             const SizedBox(width: 16),
          //             Expanded(
          //               child: DropdownButtonFormField<String>(
          //                 value: _isScheduleEnabled ? _scheduleFrequency : null,
          //                 isExpanded: true,
          //                 decoration: InputDecoration(
          //                   contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          //                   border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          //                   // Theme-aware border and label colors
          //                   enabledBorder: OutlineInputBorder(
          //                     borderRadius: BorderRadius.circular(8),
          //                     borderSide: BorderSide(color: colorScheme.outline),
          //                   ),
          //                 ),
          //                 items: _frequencies.map((String value) {
          //                   return DropdownMenuItem<String>(
          //                     value: value,
          //                     child: Text(
          //                       value,
          //                       style: TextStyle(color: colorScheme.onSurface),
          //                     ),
          //                   );
          //                 }).toList(),
          //                 // Disable dropdown if schedule is off or another process is running
          //                 onChanged: _isScheduleEnabled && !isBusy ? _changeFrequency : null,
          //                 style: TextStyle(color: colorScheme.onSurface),
          //               ),
          //             ),
          //           ],
          //         ),
          //       ],
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }
}
