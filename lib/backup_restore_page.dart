// backup_restore_page.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:external_path/external_path.dart'; // Import for downloads folder
import 'sembast_helper.dart';

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({super.key});

  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends State<BackupRestorePage> {
  String? _exportFilePath;
  bool _isExporting = false;
  bool _isImporting = false;

  /// Exports the database to the user's Downloads folder.
  Future<void> _exportData() async {
    setState(() {
      _isExporting = true;
      _exportFilePath = null; // Clear previous path
    });

    // Get the Downloads directory path
    String? downloadsPath;
    try {
      downloadsPath = await ExternalPath.getExternalStoragePublicDirectory(
          ExternalPath.DIRECTORY_DOWNLOADS);
    } catch (e) {
      // Fallback to app's documents directory if downloads path fails
      final directory = await getApplicationDocumentsDirectory();
      downloadsPath = directory.path;
      print('Could not get Downloads directory, using application documents: $e');
    }

    if (downloadsPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not determine backup location.')),
      );
      setState(() {
        _isExporting = false;
      });
      return;
    }

    final path = await SembastHelper.instance.exportDatabaseToFile(); // Uses the new method

    if (path != null) {
      // Move the exported file to the Downloads directory
      try {
        final fileName = p.basename(path);
        final destinationPath = p.join(downloadsPath, fileName);
        final exportedFile = File(path);
        await exportedFile.rename(destinationPath); // Move the file

        setState(() {
          _exportFilePath = destinationPath; // Update path to the new location
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup saved to Downloads: $_exportFilePath')),
        );
      } catch (e) {
        print('Error moving backup to Downloads folder: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup created, but could not move to Downloads: $e')),
        );
        // Keep the original path if move fails
        setState(() {
          _exportFilePath = path;
        });
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to export data.')),
      );
    }

    setState(() {
      _isExporting = false;
    });
  }

  /// Imports data from a selected file.
  Future<void> _importData() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jsonl'], // Sembast JSON Lines format
        dialogTitle: 'Select a backup file',
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _isImporting = true;
        });

        final importPath = result.files.single.path!;
        final success = await SembastHelper.instance.importDatabaseFromFile(importPath); // Uses the new method

        setState(() {
          _isImporting = false;
        });

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Data restored successfully!')),
          );
          // Optionally, navigate back or refresh the UI
          // Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to import data. Ensure the file is a valid Sembast backup.')),
          );
        }
      }
    } on PlatformException catch (e) {
      setState(() {
        _isImporting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Permission error: ${e.message}')),
      );
    } catch (e) {
      setState(() {
        _isImporting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking file: $e')),
      );
    }
  }

  /// Helper to open the file location.
  Future<void> _openFileLocation(String filePath) async {
    final uri = Uri.file(filePath);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open file location: $filePath')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // --- Backup Section ---
              ElevatedButton.icon(
                icon: const Icon(Icons.backup_outlined),
                label: const Text('Export Data'),
                onPressed: _isExporting ? null : _exportData,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(250, 50),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                ),
              ),
              if (_isExporting)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Text('Exporting...', style: TextStyle(color: Theme.of(context).primaryColor)),
                ),
              if (_exportFilePath != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Column(
                    children: [
                      const Icon(Icons.folder_open_outlined, size: 40),
                      const SizedBox(height: 8),
                      Text(
                        'Backup created:',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _exportFilePath!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      TextButton(
                        onPressed: () => _openFileLocation(_exportFilePath!),
                        child: const Text('Open in File Manager'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 40),

              // --- Restore Section ---
              ElevatedButton.icon(
                icon: const Icon(Icons.restore_page),
                label: const Text('Import Data'),
                onPressed: _isImporting ? null : _importData,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(250, 50),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  backgroundColor: Colors.orange.shade700, // Different color for restore
                ),
              ),
              if (_isImporting)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Text('Importing...', style: TextStyle(color: Colors.orange.shade700)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}