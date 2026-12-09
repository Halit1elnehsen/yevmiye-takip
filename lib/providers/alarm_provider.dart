import 'dart:io';
import 'dart:math';

import 'package:alarm/alarm.dart' as alarm_pkg;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:yevmiye_takip/database/database_helper.dart';
import 'package:yevmiye_takip/models/alarm.dart';

class AlarmProvider with ChangeNotifier {
  static const _alarmPermissionChannel =
      MethodChannel('com.yevmiye/alarm_permissions');
  static const _weeklyAlarmChannel = MethodChannel('com.yevmiye/weekly_alarms');
  List<Alarm> _alarms = [];
  bool _isLoading = false;

  List<Alarm> get alarms => _alarms;
  bool get isLoading => _isLoading;

  Future<bool> requestAlarmPermissions() async {
    if (kIsWeb) return true;

    final notification = await Permission.notification.request();
    if (!notification.isGranted) return false;

    if (alarm_pkg.Alarm.android) {
      final exactAlarm = await Permission.scheduleExactAlarm.request();
      if (!exactAlarm.isGranted) return false;

      final hasFullScreenPermission = await _alarmPermissionChannel
              .invokeMethod<bool>('hasFullScreenIntentPermission') ??
          true;
      if (!hasFullScreenPermission) {
        await _alarmPermissionChannel
            .invokeMethod<void>('openFullScreenIntentSettings');
        return false;
      }
    }
    return true;
  }

  Future<void> loadAlarms({
    String title = 'Wage reminder',
    String body = 'Record today’s wages.',
    String snooze = 'Snooze 10m',
    String stop = 'Stop',
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      _alarms = await DatabaseHelper.instance.getAllAlarms();
      if (!kIsWeb) {
        var pluginAlarms = await alarm_pkg.Alarm.getAlarms();
        final persistedIds = <int>{};
        for (var alarm in List<Alarm>.from(_alarms)) {
          if (alarm.id == null) continue;
          if (!alarm.isActive) {
            await _stopNativeAlarms(alarm);
            continue;
          }

          var systemId = alarm.systemAlarmId ?? alarm.id!;
          if (alarm.repeatDays.isNotEmpty && alarm_pkg.Alarm.android) {
            final nativeId = await _getWeeklySystemId(alarm.id!);
            if (nativeId != null &&
                pluginAlarms.any((item) => item.id == nativeId)) {
              systemId = nativeId;
              if (alarm.systemAlarmId != nativeId) {
                alarm = alarm.copyWith(systemAlarmId: nativeId);
                await DatabaseHelper.instance.updateAlarm(alarm);
                _replaceWithoutNotify(alarm);
              }
            }
          }
          persistedIds.add(systemId);
          final alreadyScheduled =
              pluginAlarms.any((item) => item.id == systemId);
          if (!alreadyScheduled &&
              !alarm_pkg.Alarm.ringing.value.containsId(systemId)) {
            if (alarm.repeatDays.isNotEmpty && alarm_pkg.Alarm.android) {
              await _registerWeeklyAlarm(alarm, systemId);
            }
            await _schedule(alarm, systemId,
                title: title, body: body, snooze: snooze, stop: stop);
            pluginAlarms = await alarm_pkg.Alarm.getAlarms();
          } else if (alarm.repeatDays.isNotEmpty && alarm_pkg.Alarm.android) {
            // Also migrates alarms created before native weekly scheduling was
            // added, without moving their next occurrence.
            await _registerWeeklyAlarm(alarm, systemId);
          }
        }

        final ringingIds =
            alarm_pkg.Alarm.ringing.value.alarms.map((item) => item.id).toSet();
        for (final oldAlarm in pluginAlarms) {
          if (!persistedIds.contains(oldAlarm.id) &&
              !ringingIds.contains(oldAlarm.id)) {
            await alarm_pkg.Alarm.stop(oldAlarm.id);
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading alarms: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addAlarm(
    int hour,
    int minute,
    String label, {
    String? ringtonePath,
    List<int> repeatDays = const [],
    bool vibrate = true,
    String title = 'Wage reminder',
    String body = 'Record today’s wages.',
    String snooze = 'Snooze 10m',
    String stop = 'Stop',
  }) async {
    if (!await requestAlarmPermissions()) return false;

    final alarm = Alarm(
      hour: hour,
      minute: minute,
      label: label,
      ringtonePath: ringtonePath,
      repeatDays: repeatDays,
      vibrate: vibrate,
      createdAt: DateTime.now().toIso8601String(),
    );
    final id = await DatabaseHelper.instance.insertAlarm(alarm);
    final newAlarm = alarm.copyWith(id: id);
    _alarms = [..._alarms, newAlarm]..sort(_compareAlarms);

    if (!kIsWeb) {
      if (newAlarm.repeatDays.isNotEmpty && alarm_pkg.Alarm.android) {
        await _registerWeeklyAlarm(newAlarm, id);
      }
      await _schedule(
        newAlarm,
        id,
        title: title,
        body: body,
        snooze: snooze,
        stop: stop,
      );
    }
    notifyListeners();
    return true;
  }

  Future<bool> toggleAlarm(
    Alarm alarm, {
    String title = 'Wage reminder',
    String body = 'Record today’s wages.',
    String snooze = 'Snooze 10m',
    String stop = 'Stop',
  }) async {
    final newStatus = !alarm.isActive;
    if (newStatus && !await requestAlarmPermissions()) return false;

    final updatedAlarm = alarm.copyWith(isActive: newStatus);
    await DatabaseHelper.instance.updateAlarm(updatedAlarm);

    if (!kIsWeb && alarm.id != null) {
      await _stopNativeAlarms(alarm);
      if (newStatus) {
        if (updatedAlarm.repeatDays.isNotEmpty && alarm_pkg.Alarm.android) {
          await _registerWeeklyAlarm(
              updatedAlarm, alarm.systemAlarmId ?? alarm.id!);
        }
        await _schedule(updatedAlarm, alarm.systemAlarmId ?? alarm.id!,
            title: title, body: body, snooze: snooze, stop: stop);
      }
    }
    _replace(updatedAlarm);
    return true;
  }

  Future<bool> updateAlarm(
    Alarm alarm, {
    String title = 'Wage reminder',
    String body = 'Record today’s wages.',
    String snooze = 'Snooze 10m',
    String stop = 'Stop',
  }) async {
    if (alarm.isActive && !await requestAlarmPermissions()) return false;
    await DatabaseHelper.instance.updateAlarm(alarm);

    if (!kIsWeb && alarm.id != null) {
      await _stopNativeAlarms(alarm);
      if (alarm.isActive) {
        if (alarm.repeatDays.isNotEmpty && alarm_pkg.Alarm.android) {
          await _registerWeeklyAlarm(alarm, alarm.systemAlarmId ?? alarm.id!);
        }
        await _schedule(alarm, alarm.systemAlarmId ?? alarm.id!,
            title: title, body: body, snooze: snooze, stop: stop);
      }
    }
    _replace(alarm);
    return true;
  }

  /// Called as soon as an alarm starts ringing. Repeating alarms are moved to
  /// a new system ID so stopping the current occurrence cannot cancel the next.
  Future<void> handleAlarmRinging(
    alarm_pkg.AlarmSettings ringing, {
    String title = 'Wage reminder',
    String body = 'Record today’s wages.',
    String snooze = 'Snooze 10m',
    String stop = 'Stop',
  }) async {
    if (kIsWeb) return;
    final parentId = int.tryParse(ringing.payload ?? '');
    final index = _alarms.indexWhere((alarm) =>
        alarm.id == parentId ||
        (alarm.systemAlarmId ?? alarm.id) == ringing.id);
    if (index == -1) return;

    final alarm = _alarms[index];
    if (!alarm.isActive ||
        (alarm.systemAlarmId != null && alarm.systemAlarmId != ringing.id)) {
      return;
    }
    if (alarm.repeatDays.isEmpty) {
      final inactive = alarm.copyWith(
        isActive: false,
        clearSystemAlarmId: true,
      );
      await DatabaseHelper.instance.updateAlarm(inactive);
      _replace(inactive);
      return;
    }

    if (alarm_pkg.Alarm.android) {
      // Android has already armed the following occurrence in AlarmReceiver.
      // Keep the database pointed at that future alarm; the current ringing
      // instance will be stopped independently by the alarm screen.
      final nextSystemId = await _getWeeklySystemId(alarm.id!);
      if (nextSystemId != null && nextSystemId != alarm.systemAlarmId) {
        final updated = alarm.copyWith(systemAlarmId: nextSystemId);
        await DatabaseHelper.instance.updateAlarm(updated);
        _replace(updated);
      }
      return;
    }

    final nextSystemId = await _newSystemId();
    final updated = alarm.copyWith(systemAlarmId: nextSystemId);
    await DatabaseHelper.instance.updateAlarm(updated);
    _replace(updated);
    await _schedule(
      updated,
      nextSystemId,
      after: ringing.dateTime,
      title: title,
      body: body,
      snooze: snooze,
      stop: stop,
    );
  }

  Future<bool> deleteAlarm(int id) async {
    try {
      final matching = _alarms.where((item) => item.id == id);
      final alarm = matching.isEmpty ? null : matching.first;
      final deleted = await DatabaseHelper.instance.deleteAlarm(id);
      if (deleted <= 0) return false;
      if (!kIsWeb && alarm != null) {
        await _stopNativeAlarms(alarm);
      }
      _alarms = List.from(_alarms)..removeWhere((item) => item.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Alarm delete error: $e');
      return false;
    }
  }

  Future<void> _schedule(
    Alarm alarm,
    int systemId, {
    DateTime? after,
    required String title,
    required String body,
    required String snooze,
    required String stop,
  }) async {
    if (kIsWeb || alarm.id == null || !alarm.isActive) return;
    final next = nextOccurrence(alarm, after: after ?? DateTime.now());
    final audioPath = alarm.ringtonePath;
    final usableAudioPath = audioPath == null ||
            audioPath.startsWith('assets/') ||
            await File(audioPath).exists()
        ? audioPath
        : null;

    final settings = alarm_pkg.AlarmSettings(
      id: systemId,
      dateTime: next,
      payload: alarm.id.toString(),
      assetAudioPath: usableAudioPath,
      loopAudio: true,
      vibrate: alarm.vibrate,
      volumeSettings: alarm_pkg.VolumeSettings.fade(
        volume: 1,
        fadeDuration: const Duration(seconds: 3),
      ),
      notificationSettings: alarm_pkg.NotificationSettings(
        title: title,
        body: alarm.label.isNotEmpty ? alarm.label : body,
        stopButton: stop,
        androidSnoozeButton: snooze,
        androidStopAlarmOnDismiss: false,
        icon: null,
      ),
      androidSnoozeDuration: const Duration(minutes: 10),
      warningNotificationOnKill: true,
      androidFullScreenIntent: true,
    );
    await alarm_pkg.Alarm.set(alarmSettings: settings);
  }

  DateTime nextOccurrence(Alarm alarm, {DateTime? after}) {
    after ??= DateTime.now();
    for (var offset = 0; offset <= 7; offset++) {
      final date = DateTime(after.year, after.month, after.day + offset,
          alarm.hour, alarm.minute);
      if (alarm.repeatDays.isNotEmpty &&
          !alarm.repeatDays.contains(date.weekday)) continue;
      if (date.isAfter(after)) return date;
    }
    // A nonempty repeat set always yields a date within seven days.
    return DateTime(
        after.year, after.month, after.day + 1, alarm.hour, alarm.minute);
  }

  Future<int> _newSystemId() async {
    final used =
        (await alarm_pkg.Alarm.getAlarms()).map((item) => item.id).toSet();
    final random = Random.secure();
    int candidate;
    do {
      candidate = 100000 + random.nextInt(2000000000);
    } while (used.contains(candidate) ||
        _alarms.any((alarm) => alarm.id == candidate));
    return candidate;
  }

  Future<int?> _getWeeklySystemId(int parentId) async {
    if (!alarm_pkg.Alarm.android) return null;
    return _weeklyAlarmChannel.invokeMethod<int>(
      'getWeeklyAlarmSystemId',
      {'parentId': parentId},
    );
  }

  Future<void> _registerWeeklyAlarm(Alarm alarm, int systemId) async {
    if (!alarm_pkg.Alarm.android ||
        alarm.id == null ||
        alarm.repeatDays.isEmpty) {
      return;
    }
    await _weeklyAlarmChannel.invokeMethod<bool>('setWeeklyAlarm', {
      'parentId': alarm.id,
      'systemId': systemId,
      'days': alarm.repeatDays,
    });
  }

  Future<void> _stopNativeAlarms(Alarm alarm) async {
    if (alarm.id == null) return;
    final ids = <int>{alarm.id!};
    if (alarm.systemAlarmId != null) ids.add(alarm.systemAlarmId!);
    if (alarm_pkg.Alarm.android) {
      final scheduledIds = await _weeklyAlarmChannel.invokeListMethod<int>(
        'clearWeeklyAlarm',
        {'parentId': alarm.id},
      );
      if (scheduledIds != null) ids.addAll(scheduledIds);
    }
    for (final ringing in alarm_pkg.Alarm.ringing.value.alarms) {
      if (ringing.payload == alarm.id.toString()) ids.add(ringing.id);
    }
    for (final id in ids) {
      await alarm_pkg.Alarm.stop(id);
    }
  }

  void _replace(Alarm alarm) {
    final index = _alarms.indexWhere((item) => item.id == alarm.id);
    if (index == -1) return;
    _alarms[index] = alarm;
    _alarms.sort(_compareAlarms);
    notifyListeners();
  }

  void _replaceWithoutNotify(Alarm alarm) {
    final index = _alarms.indexWhere((item) => item.id == alarm.id);
    if (index == -1) return;
    _alarms[index] = alarm;
  }

  int _compareAlarms(Alarm a, Alarm b) {
    if (a.hour == b.hour) return a.minute.compareTo(b.minute);
    return a.hour.compareTo(b.hour);
  }
}
