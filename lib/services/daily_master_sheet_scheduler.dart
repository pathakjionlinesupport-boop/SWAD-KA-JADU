import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'gemini_local_action_service.dart';

const String _dailyMasterSheetTask = 'swadDailyMasterSheet10pm';

@pragma('vm:entry-point')
void dailyMasterSheetCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != _dailyMasterSheetTask) return true;
    WidgetsFlutterBinding.ensureInitialized();
    try {
      final result = await GeminiLocalActionService.instance
          .createDailyMasterSheet(scheduled: true);
      return result['ok'] == true;
    } catch (_) {
      return false;
    }
  });
}

class DailyMasterSheetScheduler {
  DailyMasterSheetScheduler._();

  static bool _initialized = false;
  static bool _initializing = false;

  static Future<void> initialize() async {
    if (_initialized || _initializing) return;
    _initializing = true;
    try {
      await Workmanager().initialize(
        dailyMasterSheetCallbackDispatcher,
        isInDebugMode: false,
      );
      final now = DateTime.now();
      var nextRun = DateTime(now.year, now.month, now.day, 22);
      if (!nextRun.isAfter(now) && now.hour < 22) {
        nextRun = nextRun.add(const Duration(days: 1));
      }
      await Workmanager().registerPeriodicTask(
        _dailyMasterSheetTask,
        _dailyMasterSheetTask,
        frequency: const Duration(hours: 24),
        initialDelay: nextRun.difference(now),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
        constraints: Constraints(networkType: NetworkType.not_required),
      );
      _initialized = true;
    } catch (_) {
      // Scheduling must never prevent the app from opening.
    } finally {
      _initializing = false;
    }
  }
}
