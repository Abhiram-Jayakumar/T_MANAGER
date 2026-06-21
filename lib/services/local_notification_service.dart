import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/liability.dart';
import '../models/task.dart';
import '../utils/formatters.dart';
import 'alarm_router.dart';
import 'notification_service.dart';

/// On-device reminders via flutter_local_notifications.
///
/// All plugin calls are defensive (try/catch) so a permission/OS quirk never
/// crashes task editing — a missed reminder is preferable to a broken save.
class LocalNotificationService implements NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;

  // Pre-due reminder channel (custom notification sound). A "_v2" suffix forces
  // Android to recreate the channel with the sound — channels are immutable once
  // created, so the id must change when the sound does.
  static const String _channelId = 'task_reminders_v2';
  static const String _channelName = 'Task reminders';
  static const String _channelDescription =
      'Reminders for upcoming and due tasks';

  // "Time is up" alarm channel — full-screen, alarm-volume looping ringtone.
  static const String _alarmChannelId = 'task_alarms';
  static const String _alarmChannelName = 'Task alarms';
  static const String _alarmChannelDescription =
      'Full-screen alarm when a task\'s due time arrives';

  static const String _emiChannelId = 'emi_reminders';
  static const String _emiChannelName = 'EMI reminders';
  static const String _emiChannelDescription =
      'Reminders for upcoming loan / EMI due dates';

  static const RawResourceAndroidNotificationSound _reminderSound =
      RawResourceAndroidNotificationSound('reminder_sound');
  static const RawResourceAndroidNotificationSound _alarmSound =
      RawResourceAndroidNotificationSound('alarm_sound');

  /// FLAG_INSISTENT — loops the alarm sound until the user acts on it.
  static final Int32List _insistentFlag = Int32List.fromList(<int>[4]);

  /// Hour of day (local) that EMI reminders fire.
  static const int _emiReminderHour = 9;

  @override
  Future<void> init() async {
    if (_ready || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      await _configureLocalTimeZone();

      const InitializationSettings settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          // We request permission explicitly via requestPermission().
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: _onNotificationResponse,
      );
      await _createChannels();
      _ready = true;
      // If the app was launched by tapping an alarm notification, route to it.
      await _handleLaunchByNotification();
    } catch (e) {
      debugPrint('NotificationService.init failed: $e');
    }
  }

  /// Sets tz.local to the device's IANA zone. Without this, the timezone
  /// package defaults to UTC and every scheduled reminder fires offset by the
  /// device's UTC offset (e.g. +5:30 → reminders land hours after the due time).
  Future<void> _configureLocalTimeZone() async {
    try {
      final String name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (e) {
      debugPrint('Timezone resolve failed (defaulting to UTC): $e');
    }
  }

  Future<void> _createChannels() async {
    final AndroidFlutterLocalNotificationsPlugin? android =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    await android.createNotificationChannel(const AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.high,
      sound: _reminderSound,
      playSound: true,
    ));

    await android.createNotificationChannel(const AndroidNotificationChannel(
      _alarmChannelId,
      _alarmChannelName,
      description: _alarmChannelDescription,
      importance: Importance.max,
      sound: _alarmSound,
      playSound: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableVibration: true,
    ));

    await android.createNotificationChannel(const AndroidNotificationChannel(
      _emiChannelId,
      _emiChannelName,
      description: _emiChannelDescription,
      importance: Importance.high,
    ));
  }

  void _onNotificationResponse(NotificationResponse response) {
    final String? payload = response.payload;
    if (payload != null && payload.startsWith('alarm:')) {
      routeToAlarm(payload.substring('alarm:'.length));
    }
  }

  Future<void> _handleLaunchByNotification() async {
    try {
      final NotificationAppLaunchDetails? details =
          await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp ?? false) {
        final String? payload = details!.notificationResponse?.payload;
        if (payload != null && payload.startsWith('alarm:')) {
          // Defer so the navigator is mounted before we push.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            routeToAlarm(payload.substring('alarm:'.length));
          });
        }
      }
    } catch (e) {
      debugPrint('handleLaunchByNotification failed: $e');
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (kIsWeb) return true;
    try {
      final AndroidFlutterLocalNotificationsPlugin? android =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final bool? granted = await android.requestNotificationsPermission();
        await android.requestExactAlarmsPermission();
        return granted ?? true;
      }

      final IOSFlutterLocalNotificationsPlugin? ios =
          _plugin.resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final bool? granted = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
      return true;
    } catch (e) {
      debugPrint('NotificationService.requestPermission failed: $e');
      return false;
    }
  }

  @override
  Future<void> scheduleReminder(Task task) async {
    if (kIsWeb) return;
    // Always clear the previous schedule first (handles edits).
    await cancelReminder(task.id);
    if (!_ready) await init();
    if (!_ready) return;

    final DateTime now = DateTime.now();

    // 1) Pre-due reminder (only if the task has one enabled and it's future).
    final DateTime? remindAt = task.reminderAt;
    if (remindAt != null && remindAt.isAfter(now)) {
      await _zoned(
        id: notificationIdFor(task.id),
        title: task.title,
        body: _reminderBody(task),
        fireAt: remindAt,
        details: _reminderDetails(),
        payload: task.id,
      );
    }

    // 2) "Time is up" alarm at the due time (for every open, future task).
    if (!task.isDone && task.dueAt.isAfter(now)) {
      await _zoned(
        id: alarmNotificationIdFor(task.id),
        title: '⏰ Time\'s up: ${task.title}',
        body: 'This task was due now · ${task.category.label}',
        fireAt: task.dueAt,
        details: _alarmDetails(),
        payload: 'alarm:${task.id}',
      );
    }
  }

  /// Schedules a single zoned notification, retrying inexactly if exact alarms
  /// are disallowed by the OS.
  Future<void> _zoned({
    required int id,
    required String title,
    required String body,
    required DateTime fireAt,
    required NotificationDetails details,
    required String payload,
  }) async {
    final tz.TZDateTime scheduled = tz.TZDateTime.from(fireAt, tz.local);
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
    } catch (_) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduled,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: payload,
        );
      } catch (e) {
        debugPrint('zonedSchedule failed for $id: $e');
      }
    }
  }

  NotificationDetails _reminderDetails() => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          sound: _reminderSound,
        ),
        iOS: DarwinNotificationDetails(),
      );

  NotificationDetails _alarmDetails() => NotificationDetails(
        android: AndroidNotificationDetails(
          _alarmChannelId,
          _alarmChannelName,
          channelDescription: _alarmChannelDescription,
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          fullScreenIntent: true,
          sound: _alarmSound,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          additionalFlags: _insistentFlag,
        ),
        iOS: const DarwinNotificationDetails(
          interruptionLevel: InterruptionLevel.critical,
        ),
      );

  @override
  Future<void> cancelReminder(String taskId) async {
    if (kIsWeb) return;
    try {
      await _plugin.cancel(id: notificationIdFor(taskId));
      await _plugin.cancel(id: alarmNotificationIdFor(taskId));
    } catch (e) {
      debugPrint('cancelReminder failed: $e');
    }
  }

  @override
  Future<void> scheduleLiabilityReminders(Liability liability) async {
    if (kIsWeb) return;
    await cancelLiabilityReminders(liability.id);
    if (liability.balance <= 0 || liability.emiAmount <= 0) return;
    if (!_ready) await init();
    if (!_ready) return;

    final DateTime now = DateTime.now();
    final DateTime dueDate = liability.nextDueDate(now);

    const NotificationDetails details = NotificationDetails(
      android: AndroidNotificationDetails(
        _emiChannelId,
        _emiChannelName,
        channelDescription: _emiChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    for (final int daysBefore in kLiabilityReminderOffsets) {
      final DateTime fireAt = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day - daysBefore,
        _emiReminderHour,
      );
      if (!fireAt.isAfter(now)) continue;

      final int id = liabilityNotificationId(liability.id, daysBefore);
      final String body =
          '${Formatters.money(liability.emiAmount)} due ${_dueInWords(daysBefore)}';

      await _zoned(
        id: id,
        title: '${liability.name} payment',
        body: body,
        fireAt: fireAt,
        details: details,
        payload: 'emi:${liability.id}',
      );
    }
  }

  @override
  Future<void> cancelLiabilityReminders(String liabilityId) async {
    if (kIsWeb) return;
    for (final int daysBefore in kLiabilityReminderOffsets) {
      try {
        await _plugin.cancel(id: liabilityNotificationId(liabilityId, daysBefore));
      } catch (e) {
        debugPrint('cancelLiabilityReminders failed: $e');
      }
    }
  }

  @override
  Future<void> cancelAll() async {
    if (kIsWeb) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('cancelAll failed: $e');
    }
  }

  String _dueInWords(int daysBefore) {
    if (daysBefore == 1) return 'tomorrow';
    return 'in $daysBefore days';
  }

  String _reminderBody(Task task) {
    if (task.reminder == TaskReminder.onTime) {
      return 'Due now · ${task.category.label}';
    }
    return 'Coming up · ${task.category.label}';
  }
}
