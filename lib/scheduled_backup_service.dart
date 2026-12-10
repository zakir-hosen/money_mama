import 'package:workmanager/workmanager.dart';
import 'package:flutter/foundation.dart';
import 'sembast_helper.dart';

/// The name of the unique periodic task for Workmanager.
const String _periodicBackupTask = 'periodicBackupTask';

/// A class to manage the registration and cancellation of the Workmanager background task.
class ScheduledBackupService {

  /// Determines the minimum time interval for Workmanager based on the selected frequency.
  static Duration _getInterval(String frequency) {
    switch (frequency) {
      case 'Daily':
      // Workmanager minimum is 15 minutes, but for a daily task, 24 hours is appropriate.
        return const Duration(days: 1);
      case 'Weekly':
        return const Duration(days: 7);
      case 'Monthly':
      // Estimate a month as 30 days for scheduling purposes.
        return const Duration(days: 30);
      case 'Default':
      default:
      // Use a safe default interval
        return const Duration(days: 7);
    }
  }

  /// Registers or cancels the periodic Workmanager task based on the user's preference.
  static Future<void> updateSchedule(bool isEnabled, String frequency) async {
    if (isEnabled) {
      final interval = _getInterval(frequency);

      // Cancel any existing task first to ensure we don't have duplicates
      await Workmanager().cancelByUniqueName(_periodicBackupTask);

      // Register the new periodic task
      await Workmanager().registerPeriodicTask(
        _periodicBackupTask,
        _periodicBackupTask, // Task name (must match when initialized in main.dart)
        frequency: interval,
        // Set constraints to ensure it only runs when appropriate
        constraints: Constraints(
          networkType: NetworkType.connected,
          requiresBatteryNotLow: true,
        ),
      );
      debugPrint('Scheduled backup registered: $frequency, Interval: ${interval.inMinutes} minutes');
    } else {
      // Cancel the task if disabled
      await Workmanager().cancelByUniqueName(_periodicBackupTask);
      debugPrint('Scheduled backup cancelled.');
    }
  }

  /// This is the entry point that Workmanager calls in the background isolate.
  /// It must be a static function.
  @pragma('vm:entry-point')
  static Future<bool> backgroundTaskEntrypoint(String taskName, dynamic inputData) async {
    debugPrint('Executing background task: $taskName');

    // We only have one task, but we use a switch for future expansion.
    switch (taskName) {
      case _periodicBackupTask:
        try {
          // Initialize Sembast before using it in a background isolate
          await SembastHelper.instance.init();

          // Perform the non-interactive backup
          final success = await SembastHelper.instance.backupToGoogleDrive(isScheduled: true);

          if (success) {
            debugPrint('Scheduled backup successful!');
            return Future.value(true);
          } else {
            // Log failure, but return true so Workmanager can retry later (or based on its policy)
            debugPrint('Scheduled backup failed. Waiting for next attempt.');
            return Future.value(true);
          }
        } catch (err) {
          debugPrint('Scheduled backup encountered an error: $err');
          return Future.value(false); // Returning false suggests a severe failure, forcing a retry.
        }
    }
    return Future.value(false); // Unknown task
  }
}
