import 'package:flutter/material.dart';

import 'sembast_helper.dart';
import 'google_drive_api_service.dart';
import 'scheduled_backup_service.dart'; // Import for scheduling logic
import 'dart:io'; // Import for File operations

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({super.key});

  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}


class _BackupRestorePageState extends State<BackupRestorePage> {
  // Use the SembastHelper singleton instance
  final SembastHelper _sembastHelper = SembastHelper.instance;
  final GoogleDriveService _driveService = GoogleDriveService.instance;

  bool _isBackingUp = false;
  bool _isRestoring = false;
  bool _isLocalBackingUp = false; // New state for local backup
  bool _isLocalRestoring = false; // New state for local restore

  // New state variables for scheduling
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
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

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

  // --- NEW LOCAL BACKUP LOGIC ---
  Future<void> _backupDataToLocal() async {
    if (_isLocalBackingUp) return;
    setState(() => _isLocalBackingUp = true);

    try {
      final filePath = await _sembastHelper.backupToLocalFile();
      if (filePath != null) {
        _showSnackBar('Backup saved to: $filePath');
      } else {
        _showSnackBar('Local backup failed.', isError: true);
      }
    } catch (e) {
      _showSnackBar('An unexpected error occurred: ${e.toString()}', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLocalBackingUp = false);
      }
    }
  }

  Future<void> _restoreDataFromLocal() async {
    if (_isLocalRestoring) return;

    // In a real app, you would prompt a file picker here.
    // For this example, we assume the user is trying to restore from the
    // default location where we saved the backup.

    setState(() => _isLocalRestoring = true);

    try {
      final success = await _sembastHelper.restoreFromLocalFile();
      if (success) {
        _showSnackBar('Restore successful from local file! Restart app.');
      } else {
        _showSnackBar('Local restore failed. Backup file not found.', isError: true);
      }
    } catch (e) {
      _showSnackBar('An unexpected error occurred: ${e.toString()}', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLocalRestoring = false);
      }
    }
  }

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
    // Disable all buttons if any operation is running
    final isBusy = _isBackingUp || _isRestoring || _isLocalBackingUp || _isLocalRestoring;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore'),
        centerTitle: true,
      ),
      body: ListView( // Changed Column to ListView for scrollability
        padding: const EdgeInsets.all(16.0),
        children: [
          // CARD 1: Manual Drive Backup
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Backup to Google Drive',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Requires Google Cloud configuration (SHA-1 key) to work.',
                    style: TextStyle(fontSize: 14, color: Colors.redAccent),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: _isBackingUp
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                        : const Icon(Icons.cloud_upload),
                    label: Text(_isBackingUp ? 'Backing Up...' : 'Backup to Drive'),
                    onPressed: isBusy ? null : _backupDataToDrive,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.blue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: _isRestoring
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                        : const Icon(Icons.cloud_download),
                    label: Text(_isRestoring ? 'Restoring...' : 'Restore from Drive'),
                    onPressed: isBusy ? null : _restoreDataFromDrive,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.blue.shade300,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign Out of Google Drive'),
                    onPressed: isBusy ? null : _signOutGoogleDrive,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.red,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // CARD 2: Local File Backup/Restore (New Section)
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Local File Backup',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Saves data to a file on your device (no Google Cloud needed).',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: _isLocalBackingUp
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                        : const Icon(Icons.save),
                    label: Text(_isLocalBackingUp ? 'Saving Locally...' : 'Backup to Local File'),
                    onPressed: isBusy ? null : _backupDataToLocal,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.teal,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: _isLocalRestoring
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                        : const Icon(Icons.folder_open),
                    label: Text(_isLocalRestoring ? 'Loading Local Data...' : 'Restore from Local File'),
                    onPressed: isBusy ? null : _restoreDataFromLocal,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.teal.shade300,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // CARD 3: Scheduled Backup Settings (Drive only, scheduling local is more complex)
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Scheduled Drive Backup',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Switch(
                        value: _isScheduleEnabled,
                        onChanged: (val) => isBusy ? null : _toggleSchedule(val),
                        activeColor: Colors.blue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Automatically backup your data to Google Drive in the background (requires Drive setup).',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text(
                        'Frequency:',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _isScheduleEnabled ? _scheduleFrequency : null,
                          isExpanded: true,
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          items: _frequencies.map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            );
                          }).toList(),
                          // Disable dropdown if schedule is off or another process is running
                          onChanged: _isScheduleEnabled && !isBusy ? _changeFrequency : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
