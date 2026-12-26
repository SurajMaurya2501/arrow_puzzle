import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../logic/daily_puzzle_service.dart';
import 'storage_service.dart';

/// Describes one daily reminder slot scheduled locally with zero backend.
class ReminderSlot {
  final int id;
  final int hour;
  final int minute;
  final String label;
  final String shortTime;
  final List<String> messages;
  final List<String> softenedMessages;

  const ReminderSlot({
    required this.id,
    required this.hour,
    required this.minute,
    required this.label,
    required this.shortTime,
    required this.messages,
    required this.softenedMessages,
  });
}

/// 100% local, offline, Google Play Store compliant daily reminder service.
///
/// Uses [AndroidScheduleMode.inexactAllowWhileIdle] so it requires zero
/// restricted exact-alarm permissions (`SCHEDULE_EXACT_ALARM` /
/// `USE_EXACT_ALARM`) and stays battery-friendly.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String channelId = 'arrowflow_daily_reminders';
  static const String channelName = 'Daily Puzzle Reminders';
  static const String channelDescription =
      'Gentle daily nudges to play ArrowFlow and keep your streak alive.';

  static const MethodChannel _settingsChannel =
      MethodChannel('com.suraj.arrowflow/settings');

  static const int morningId = 101;
  static const int afternoonId = 102;
  static const int eveningId = 103;

  static const List<ReminderSlot> allSlots = [
    ReminderSlot(
      id: morningId,
      hour: 10,
      minute: 30,
      label: 'Morning',
      shortTime: '10:30 AM',
      messages: [
        "Today's Daily Puzzle is ready — keep your streak alive.",
        'A fresh board is waiting. Start your morning in flow.',
        'One quick puzzle to wake up your mind.',
      ],
      softenedMessages: [
        'Nice streak! Fancy a calm campaign board today?',
        'Daily Puzzle done — ready for a relaxed round anytime.',
      ],
    ),
    ReminderSlot(
      id: afternoonId,
      hour: 15,
      minute: 30,
      label: 'Afternoon',
      shortTime: '3:30 PM',
      messages: [
        'Need a 2-minute brain break? Clear a quick board in ArrowFlow.',
        'Unwind for a moment — a crisp arrow puzzle is ready.',
        'Keep your streak glowing with a quick afternoon solve.',
      ],
      softenedMessages: [
        'Already nailed today’s Daily! Drop in for a chill board whenever.',
        'Hope your day is flowing smoothly — ArrowFlow is here if you want a break.',
      ],
    ),
    ReminderSlot(
      id: eveningId,
      hour: 20,
      minute: 30,
      label: 'Evening',
      shortTime: '8:30 PM',
      messages: [
        'Wind down with a calm board — beat your best Flow Combo tonight.',
        "Last call for today's Daily Puzzle — keep your streak going.",
        'A quiet evening puzzle before you call it a night.',
      ],
      softenedMessages: [
        'Streak secured for today! Wind down with a bonus board if you like.',
        'Great job on today’s Daily — relax with one more calm solve tonight.',
      ],
    ),
  ];

  /// Returns the active reminder slots for [frequency] (`1`, `2`, or `3`).
  static List<ReminderSlot> slotsForFrequency(int frequency) {
    final clamped = frequency.clamp(1, 3);
    return switch (clamped) {
      1 => [allSlots[0]], // Morning
      2 => [allSlots[0], allSlots[2]], // Morning & Evening
      _ => allSlots, // Morning, Afternoon, Evening
    };
  }

  /// Human-readable summary of scheduled times, e.g. `10:30 AM · 3:30 PM · 8:30 PM`.
  static String scheduleSummary(int frequency) {
    return slotsForFrequency(frequency).map((s) => s.shortTime).join(' · ');
  }

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _isSupportedPlatform = true;

  bool get isInitialized => _initialized;

  /// Initializes timezone data, local location, and the notification plugin.
  ///
  /// Safe to call multiple times; does **not** request runtime permissions so
  /// app launch never spams the user with a system dialog.
  Future<void> initialize() async {
    if (_initialized) return;

    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.macOS)) {
      _isSupportedPlatform = false;
      _initialized = true;
      return;
    }

    try {
      tz_data.initializeTimeZones();
      _configureLocalTimeZone();

      const androidSettings =
          AndroidInitializationSettings('@drawable/ic_notification');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (_) {
          // Tapping a notification opens straight into ArrowFlow (singleTop).
        },
      );

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        const channel = AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.defaultImportance,
        );
        await androidPlugin.createNotificationChannel(channel);
      }

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService.initialize skipped: $e');
      _isSupportedPlatform = false;
      _initialized = true;
    }
  }

  /// Picks the closest timezone location matching the device's current UTC
  /// offset so scheduled times align with the player's local clock without
  /// needing an extra native timezone plugin.
  void _configureLocalTimeZone() {
    final now = DateTime.now();
    final targetOffsetMs = now.timeZoneOffset.inMilliseconds;
    final locations = tz.timeZoneDatabase.locations;

    // Prefer well-known canonical zones when offset matches exactly.
    tz.Location? best;
    for (final entry in locations.entries) {
      final loc = entry.value;
      final locOffsetMs =
          tz.TZDateTime.from(now, loc).timeZoneOffset.inMilliseconds;
      if (locOffsetMs == targetOffsetMs) {
        best = loc;
        // Prefer standard Area/City identifiers (e.g., Asia/Kolkata, America/New_York).
        if (entry.key.contains('/') && !entry.key.startsWith('Etc/')) {
          break;
        }
      }
    }

    if (best != null) {
      tz.setLocalLocation(best);
    }
  }

  /// Returns whether notifications are currently permitted by the OS.
  Future<bool> areNotificationsEnabled() async {
    await initialize();
    if (!_isSupportedPlatform) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await androidPlugin?.areNotificationsEnabled() ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final perms = await iosPlugin?.checkPermissions();
        return perms?.isEnabled ?? false;
      }
      return true;
    } catch (e) {
      debugPrint('NotificationService.areNotificationsEnabled error: $e');
      return false;
    }
  }

  /// Requests the OS runtime notification permission (Android 13+ / iOS).
  ///
  /// Call only after user intent (enabling in Settings or accepting the gentle
  /// in-app prompt after completing their first level).
  Future<bool> requestPermissions() async {
    await initialize();
    if (!_isSupportedPlatform) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted =
            await androidPlugin?.requestNotificationsPermission() ?? false;
        return granted;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
        return granted;
      }
      return false;
    } catch (e) {
      debugPrint('NotificationService.requestPermissions error: $e');
      return false;
    }
  }

  /// Opens the system notification settings screen for ArrowFlow on Android.
  /// Returns `false` gracefully on unsupported platforms or failure.
  Future<bool> openAppNotificationSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final opened = await _settingsChannel
          .invokeMethod<bool>('openNotificationSettings');
      return opened ?? false;
    } catch (e) {
      debugPrint('NotificationService.openAppNotificationSettings error: $e');
      return false;
    }
  }

  /// Re-syncs local repeating reminder schedules with current preferences and
  /// today's Daily Puzzle completion status.
  ///
  /// Safe to call whenever the app opens, resumes, or a Daily Puzzle is cleared.
  Future<void> rescheduleReminders({required StorageService storage}) async {
    await initialize();
    if (!_isSupportedPlatform) return;

    if (!storage.remindersEnabled) {
      await cancelAll();
      return;
    }

    // Do not try to schedule or prompt before the player has opted in /
    // completed their first level prompt.
    if (!storage.hasPromptedReminders) {
      return;
    }

    final permitted = await areNotificationsEnabled();
    if (!permitted) {
      return;
    }

    final todayKey = DailyPuzzleService.dateKey(
      DailyPuzzleService.normalizeDate(DateTime.now()),
    );
    final completedToday = storage.isDailyCompleted(todayKey);

    await scheduleDailyReminders(
      frequency: storage.reminderFrequency,
      dailyPuzzleCompletedToday: completedToday,
    );
  }

  /// Schedules `1`, `2`, or `3` repeating daily local notifications using
  /// [AndroidScheduleMode.inexactAllowWhileIdle].
  Future<void> scheduleDailyReminders({
    required int frequency,
    bool dailyPuzzleCompletedToday = false,
  }) async {
    await initialize();
    if (!_isSupportedPlatform) return;

    try {
      // Clear previous slots first so changing frequency cleanly removes extras.
      await cancelAll();

      final activeSlots = slotsForFrequency(frequency);
      final daySeed = DateTime.now().day;

      const notificationDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@drawable/ic_notification',
          largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          color: Color(0xFF4FD8E8),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: false,
          presentSound: true,
        ),
      );

      for (final slot in activeSlots) {
        final scheduledDate = _nextInstanceOfTime(
          hour: slot.hour,
          minute: slot.minute,
          skipToday: dailyPuzzleCompletedToday,
        );
        final pool = dailyPuzzleCompletedToday
            ? slot.softenedMessages
            : slot.messages;
        final body = pool[(daySeed + slot.id) % pool.length];

        await _plugin.zonedSchedule(
          id: slot.id,
          title: 'ArrowFlow',
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'daily_reminder_${slot.id}',
        );
      }
    } catch (e) {
      debugPrint('NotificationService.scheduleDailyReminders error: $e');
    }
  }

  /// Immediately clears all scheduled ArrowFlow notifications.
  Future<void> cancelAll() async {
    await initialize();
    if (!_isSupportedPlatform) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('NotificationService.cancelAll error: $e');
    }
  }

  tz.TZDateTime _nextInstanceOfTime({
    required int hour,
    required int minute,
    bool skipToday = false,
  }) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (skipToday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
