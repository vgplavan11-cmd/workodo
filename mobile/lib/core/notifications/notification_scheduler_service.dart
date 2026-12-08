import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';
import '../../models/task.dart';
import '../../repositories/task_repository.dart';
import '../network/dio_client.dart';
import '../theme/app_theme.dart';

class NotificationChannels {
  static const String tasksScheduleId = 'workodo_tasks_schedule';
  static const String tasksScheduleName = 'Task Schedules';
  static const String tasksScheduleDesc =
      'Heads-up reminders when scheduled tasks begin';

  static const String deadlinesId = 'workodo_deadlines';
  static const String deadlinesName = 'Deadlines & Urgent Alerts';
  static const String deadlinesDesc =
      'High-priority lock-screen alerts for approaching and due deadlines';

  static const String meetingsId = 'workodo_meetings';
  static const String meetingsName = 'Team Meetings';
  static const String meetingsDesc =
      'Team meeting invites, 15-minute heads-ups, and quick-join alerts';
}

class NotificationActions {
  static const String markDone = 'mark_done';
  static const String snooze15m = 'snooze_15m';
  static const String joinNow = 'join_now';
}

class NotificationSlot {
  static const String start = 'start';
  static const String preDeadline = 'pre_deadline';
  static const String deadline = 'deadline';
  static const String meetingSync = 'meeting_sync';
  static const String meeting15m = 'meeting_15m';
  static const String meetingStart = 'meeting_start';
  static const String snooze = 'snooze';

  static const List<String> all = [
    start,
    preDeadline,
    deadline,
    meetingSync,
    meeting15m,
    meetingStart,
    snooze,
  ];
}

class NotificationPreferences {
  const NotificationPreferences({
    this.taskStartEnabled = true,
    this.deadlineWarningsEnabled = true,
    this.meetingAlertsEnabled = true,
  });

  final bool taskStartEnabled;
  final bool deadlineWarningsEnabled;
  final bool meetingAlertsEnabled;

  NotificationPreferences copyWith({
    bool? taskStartEnabled,
    bool? deadlineWarningsEnabled,
    bool? meetingAlertsEnabled,
  }) {
    return NotificationPreferences(
      taskStartEnabled: taskStartEnabled ?? this.taskStartEnabled,
      deadlineWarningsEnabled:
          deadlineWarningsEnabled ?? this.deadlineWarningsEnabled,
      meetingAlertsEnabled: meetingAlertsEnabled ?? this.meetingAlertsEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'taskStartEnabled': taskStartEnabled,
        'deadlineWarningsEnabled': deadlineWarningsEnabled,
        'meetingAlertsEnabled': meetingAlertsEnabled,
      };

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      taskStartEnabled: (json['taskStartEnabled'] as bool?) ?? true,
      deadlineWarningsEnabled:
          (json['deadlineWarningsEnabled'] as bool?) ?? true,
      meetingAlertsEnabled: (json['meetingAlertsEnabled'] as bool?) ?? true,
    );
  }
}

@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationSchedulerService.instance.handleNotificationAction(response);
}

class NotificationSchedulerService {
  NotificationSchedulerService._();

  static final NotificationSchedulerService instance =
      NotificationSchedulerService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const String _prefsKey = 'workodo_notif_prefs';
  static const String _promptedKey = 'workodo_notif_prompted';
  static const String _knownMeetingsKey = 'workodo_known_meeting_ids';

  static final _timeFmt = DateFormat('h:mm a');
  static final _dateFmt = DateFormat('EEE, MMM d');

  bool _initialized = false;
  NotificationPreferences _prefs = const NotificationPreferences();

  /// Optional foreground callbacks wired by the app once Riverpod is ready.
  Future<void> Function(String taskId)? onMarkTaskDone;
  void Function(DateTime date)? onOpenCalendarDate;

  NotificationPreferences get preferences => _prefs;

  /// Deterministic, positive 32-bit FNV-1a hash for (taskId + slot).
  static int notificationIdFor(String taskId, String slot) {
    final input = '$taskId:$slot';
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash & 0x7FFFFFFF;
  }

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    _prefs = await _loadPreferences();

    if (!_isAndroid) {
      _initialized = true;
      return;
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        handleNotificationAction(response);
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          NotificationChannels.tasksScheduleId,
          NotificationChannels.tasksScheduleName,
          description: NotificationChannels.tasksScheduleDesc,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          NotificationChannels.deadlinesId,
          NotificationChannels.deadlinesName,
          description: NotificationChannels.deadlinesDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 260, 140, 260]),
        ),
      );
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          NotificationChannels.meetingsId,
          NotificationChannels.meetingsName,
          description: NotificationChannels.meetingsDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
    }

    _initialized = true;
  }

  Future<NotificationPreferences> _loadPreferences() async {
    try {
      final raw = await _storage.read(key: _prefsKey);
      if (raw == null || raw.isEmpty) return const NotificationPreferences();
      return NotificationPreferences.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return const NotificationPreferences();
    }
  }

  Future<void> updatePreferences(
    NotificationPreferences next, {
    List<TaskItem>? currentItems,
  }) async {
    _prefs = next;
    try {
      await _storage.write(key: _prefsKey, value: jsonEncode(next.toJson()));
    } catch (_) {}
    if (currentItems != null) {
      await syncAll(currentItems);
    }
  }

  Future<void> requestPermissionsWithPrePrompt(BuildContext context) async {
    if (!_isAndroid) return;
    await initialize();

    try {
      final alreadyPrompted = await _storage.read(key: _promptedKey);
      if (alreadyPrompted == 'true') return;
      await _storage.write(key: _promptedKey, value: 'true');
    } catch (_) {}

    if (!context.mounted) return;

    final shouldEnable = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.yellowSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: AppTheme.navyDark,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Enable Alerts',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navyDark,
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'Workodo sends timely heads-up banners for task start times, approaching deadlines, and team meetings with quick-join links.',
          style: TextStyle(
            fontSize: 14,
            height: 1.4,
            color: AppTheme.inkMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text(
              'Not Now',
              style: TextStyle(
                color: AppTheme.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.yellowBright,
              foregroundColor: AppTheme.navyDark,
              minimumSize: const Size(120, 42),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Enable Alerts',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (shouldEnable == true) {
      await requestNativePermissions();
    }
  }

  Future<void> requestNativePermissions() async {
    if (!_isAndroid) return;
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;
    await androidPlugin.requestNotificationsPermission();
    await androidPlugin.requestExactAlarmsPermission();
  }

  Future<void> syncAll(
    List<TaskItem> items, {
    String? currentUserId,
  }) async {
    if (!_isAndroid) return;
    await initialize();

    // Detect newly synced meetings for members (or non-creator attendees)
    await _notifyNewMeetings(items, currentUserId: currentUserId);

    for (final item in items) {
      if (item.isCompleted) {
        await cancelForTask(item.taskId);
      } else {
        await scheduleForItem(item);
      }
    }
  }

  Future<void> _notifyNewMeetings(
    List<TaskItem> items, {
    String? currentUserId,
  }) async {
    final meetings = items.where((t) => t.isMeeting).toList();
    if (meetings.isEmpty) return;

    try {
      final rawKnown = await _storage.read(key: _knownMeetingsKey);
      final currentIds = meetings.map((m) => m.taskId).toSet();

      if (rawKnown == null) {
        // First sync: record baseline without spamming existing meetings
        await _storage.write(
          key: _knownMeetingsKey,
          value: jsonEncode(currentIds.toList()),
        );
        return;
      }

      final knownSet = (jsonDecode(rawKnown) as List<dynamic>)
          .whereType<String>()
          .toSet();
      final newlyAdded =
          meetings.where((m) => !knownSet.contains(m.taskId)).toList();

      if (newlyAdded.isNotEmpty) {
        final merged = {...knownSet, ...currentIds};
        await _storage.write(
          key: _knownMeetingsKey,
          value: jsonEncode(merged.toList()),
        );

        if (_prefs.meetingAlertsEnabled) {
          final now = DateTime.now();
          for (final m in newlyAdded) {
            if (currentUserId != null && m.creatorId == currentUserId) {
              continue; // Creator already knows they just scheduled it
            }
            if (m.endAt.isBefore(now)) continue;

            final leadName = m.creatorName ?? 'Team Lead';
            final platform = m.platformName ?? 'Meeting Link';
            await _showImmediateNotification(
              id: notificationIdFor(m.taskId, NotificationSlot.meetingSync),
              channelId: NotificationChannels.meetingsId,
              channelName: NotificationChannels.meetingsName,
              channelDesc: NotificationChannels.meetingsDesc,
              title: '📅 New Team Meeting: ${m.title}',
              body:
                  'Scheduled by $leadName for ${_dateFmt.format(m.startAt)} at ${_timeFmt.format(m.startAt)} ($platform).',
              payload: _buildPayload(m, NotificationChannels.meetingsId),
              actions: _meetingActions(m),
            );
          }
        }
      }
    } catch (_) {}
  }

  Future<void> scheduleForItem(TaskItem item) async {
    if (!_isAndroid) return;
    await initialize();

    if (item.isCompleted) {
      await cancelForTask(item.taskId);
      return;
    }

    final now = DateTime.now();

    if (item.isMeeting) {
      if (!_prefs.meetingAlertsEnabled) {
        await _cancelSlots(item.taskId, [
          NotificationSlot.meeting15m,
          NotificationSlot.meetingStart,
        ]);
        return;
      }

      final platform = item.platformName ?? 'Meeting Link';
      final fifteenMinBefore = item.startAt.subtract(const Duration(minutes: 15));

      if (fifteenMinBefore.isAfter(now)) {
        await _zonedScheduleWithFallback(
          id: notificationIdFor(item.taskId, NotificationSlot.meeting15m),
          scheduledAt: fifteenMinBefore,
          channelId: NotificationChannels.meetingsId,
          channelName: NotificationChannels.meetingsName,
          channelDesc: NotificationChannels.meetingsDesc,
          title: '🎥 Meeting in 15 mins: ${item.title}',
          body:
              'Starts at ${_timeFmt.format(item.startAt)} on $platform. Get ready to join.',
          payload: _buildPayload(item, NotificationChannels.meetingsId),
          actions: _meetingActions(item),
        );
      }

      if (item.startAt.isAfter(now)) {
        await _zonedScheduleWithFallback(
          id: notificationIdFor(item.taskId, NotificationSlot.meetingStart),
          scheduledAt: item.startAt,
          channelId: NotificationChannels.meetingsId,
          channelName: NotificationChannels.meetingsName,
          channelDesc: NotificationChannels.meetingsDesc,
          title: '🟢 Meeting starting now: ${item.title}',
          body: 'Tap "Join Now" to open $platform.',
          payload: _buildPayload(item, NotificationChannels.meetingsId),
          actions: _meetingActions(item),
        );
      }
      return;
    }

    // Regular Task (Personal or Assigned)
    if (_prefs.taskStartEnabled && item.startAt.isAfter(now)) {
      await _zonedScheduleWithFallback(
        id: notificationIdFor(item.taskId, NotificationSlot.start),
        scheduledAt: item.startAt,
        channelId: NotificationChannels.tasksScheduleId,
        channelName: NotificationChannels.tasksScheduleName,
        channelDesc: NotificationChannels.tasksScheduleDesc,
        title: '⏰ Time to start: ${item.title}',
        body:
            'Scheduled for ${_timeFmt.format(item.startAt)} – ${_timeFmt.format(item.endAt)} • Priority: ${item.priority.label}',
        payload: _buildPayload(item, NotificationChannels.tasksScheduleId),
        actions: _taskActions(),
      );
    } else if (!_prefs.taskStartEnabled) {
      await _plugin.cancel(notificationIdFor(item.taskId, NotificationSlot.start));
    }

    if (_prefs.deadlineWarningsEnabled) {
      final offsetMinutes = item.alertBeforeMinutes ?? 60;
      final preDeadlineAt =
          item.endAt.subtract(Duration(minutes: offsetMinutes));

      if (offsetMinutes > 0 && preDeadlineAt.isAfter(now)) {
        final remainingText = offsetMinutes >= 1440
            ? '${(offsetMinutes / 1440).round()} day(s)'
            : offsetMinutes >= 60
                ? '${(offsetMinutes / 60).round()} hour(s)'
                : '$offsetMinutes mins';
        await _zonedScheduleWithFallback(
          id: notificationIdFor(item.taskId, NotificationSlot.preDeadline),
          scheduledAt: preDeadlineAt,
          channelId: NotificationChannels.deadlinesId,
          channelName: NotificationChannels.deadlinesName,
          channelDesc: NotificationChannels.deadlinesDesc,
          title: '⚠️ Deadline approaching: ${item.title}',
          body: 'Due in $remainingText (${_timeFmt.format(item.endAt)}).',
          payload: _buildPayload(item, NotificationChannels.deadlinesId),
          actions: _taskActions(),
        );
      }

      if (item.endAt.isAfter(now)) {
        await _zonedScheduleWithFallback(
          id: notificationIdFor(item.taskId, NotificationSlot.deadline),
          scheduledAt: item.endAt,
          channelId: NotificationChannels.deadlinesId,
          channelName: NotificationChannels.deadlinesName,
          channelDesc: NotificationChannels.deadlinesDesc,
          title: '🚨 Task due now: ${item.title}',
          body: 'Tap to mark complete or reschedule.',
          payload: _buildPayload(item, NotificationChannels.deadlinesId),
          actions: _taskActions(),
        );
      }
    } else {
      await _cancelSlots(item.taskId, [
        NotificationSlot.preDeadline,
        NotificationSlot.deadline,
      ]);
    }
  }

  Future<void> cancelForTask(String taskId) async {
    if (!_isAndroid) return;
    await _cancelSlots(taskId, NotificationSlot.all);
  }

  Future<void> _cancelSlots(String taskId, List<String> slots) async {
    for (final slot in slots) {
      await _plugin.cancel(notificationIdFor(taskId, slot));
    }
  }

  Future<void> sendTestNotification() async {
    if (!_isAndroid) return;
    await initialize();
    await requestNativePermissions();

    await _showImmediateNotification(
      id: 990001,
      channelId: NotificationChannels.tasksScheduleId,
      channelName: NotificationChannels.tasksScheduleName,
      channelDesc: NotificationChannels.tasksScheduleDesc,
      title: '🔔 Workodo Alerts Ready',
      body:
          'Heads-up banners for tasks, deadlines, and meetings are active on your device.',
      payload: jsonEncode({
        'taskId': 'test',
        'title': 'Workodo Test Alert',
        'startAt': DateTime.now().toIso8601String(),
        'channelId': NotificationChannels.tasksScheduleId,
      }),
      actions: const [],
    );
  }

  String _buildPayload(TaskItem item, String channelId) {
    return jsonEncode({
      'taskId': item.taskId,
      'title': item.title,
      'startAt': item.startAt.toIso8601String(),
      'meetingUrl': item.meetingUrl,
      'channelId': channelId,
    });
  }

  List<AndroidNotificationAction> _taskActions() => const [
        AndroidNotificationAction(
          NotificationActions.markDone,
          'Mark Done',
          showsUserInterface: false,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          NotificationActions.snooze15m,
          'Snooze 15m',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ];

  List<AndroidNotificationAction> _meetingActions(TaskItem item) => [
        if (item.meetingUrl != null && item.meetingUrl!.isNotEmpty)
          const AndroidNotificationAction(
            NotificationActions.joinNow,
            'Join Now',
            showsUserInterface: true,
            cancelNotification: false,
          ),
      ];

  Future<void> _showImmediateNotification({
    required int id,
    required String channelId,
    required String channelName,
    required String channelDesc,
    required String title,
    required String body,
    required String payload,
    required List<AndroidNotificationAction> actions,
  }) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: Importance.max,
        priority: Priority.high,
        visibility: NotificationVisibility.public,
        actions: actions,
      ),
    );
    await _plugin.show(id, title, body, details, payload: payload);
  }

  Future<void> _zonedScheduleWithFallback({
    required int id,
    required DateTime scheduledAt,
    required String channelId,
    required String channelName,
    required String channelDesc,
    required String title,
    required String body,
    required String payload,
    required List<AndroidNotificationAction> actions,
  }) async {
    final tzTime = tz.TZDateTime.from(scheduledAt.toUtc(), tz.UTC);
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: Importance.max,
        priority: Priority.high,
        visibility: NotificationVisibility.public,
        actions: actions,
      ),
    );

    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzTime,
        details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      // Fallback if exact alarm permission is denied on Android 12+
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzTime,
        details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<void> handleNotificationAction(NotificationResponse response) async {
    final rawPayload = response.payload;
    if (rawPayload == null || rawPayload.isEmpty) return;

    Map<String, dynamic> data;
    try {
      data = jsonDecode(rawPayload) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    final taskId = data['taskId'] as String?;
    final title = (data['title'] as String?) ?? 'Workodo Reminder';
    final meetingUrl = data['meetingUrl'] as String?;
    final startAtRaw = data['startAt'] as String?;
    final actionId = response.actionId;

    if (actionId == NotificationActions.joinNow &&
        meetingUrl != null &&
        meetingUrl.isNotEmpty) {
      final uri = Uri.tryParse(meetingUrl);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return;
    }

    if (actionId == NotificationActions.markDone &&
        taskId != null &&
        taskId != 'test') {
      if (onMarkTaskDone != null) {
        await onMarkTaskDone!(taskId);
      } else {
        // Background isolate fallback using stored JWT
        final client = DioClient(storage: _storage);
        final repo = TaskRepository(client: client);
        try {
          await repo.updateTask(taskId, status: TaskStatus.completed);
        } catch (_) {}
      }
      await cancelForTask(taskId);
      return;
    }

    if (actionId == NotificationActions.snooze15m && taskId != null) {
      await initialize();
      final snoozeTime = DateTime.now().add(const Duration(minutes: 15));
      await _zonedScheduleWithFallback(
        id: notificationIdFor(taskId, NotificationSlot.snooze),
        scheduledAt: snoozeTime,
        channelId: NotificationChannels.deadlinesId,
        channelName: NotificationChannels.deadlinesName,
        channelDesc: NotificationChannels.deadlinesDesc,
        title: '⏰ Snoozed reminder: $title',
        body: 'Scheduled 15 minutes ago — tap to open in Workodo.',
        payload: rawPayload,
        actions: _taskActions(),
      );
      return;
    }

    // Default tap on notification body -> open Calendar to that item's date
    if (startAtRaw != null && onOpenCalendarDate != null) {
      final dt = DateTime.tryParse(startAtRaw);
      if (dt != null) {
        onOpenCalendarDate!(dt.toLocal());
      }
    }
  }
}
