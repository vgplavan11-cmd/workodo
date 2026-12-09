import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_manager/core/notifications/notification_scheduler_service.dart';
import 'package:task_manager/core/theme/app_theme.dart';
import 'package:task_manager/core/utils/meeting_utils.dart';
import 'package:task_manager/models/task.dart';
import 'package:task_manager/providers/calendar_provider.dart';
import 'package:task_manager/screens/auth/login_screen.dart';
import 'package:task_manager/widgets/meeting_card.dart';
import 'package:task_manager/widgets/new_personal_task_sheet.dart';
import 'package:task_manager/widgets/notifications_alerts_sheet.dart';
import 'package:task_manager/widgets/task_card.dart';
import 'package:task_manager/widgets/task_form.dart';

void main() {
  testWidgets(
      'LoginScreen renders Workodo, Email Address, Password, visibility toggle, and Log In',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LoginScreen(),
        ),
      ),
    );

    expect(find.text('Workodo'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.textContaining('New Team Lead?'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
  });

  testWidgets('TaskCard displays title, task type label, and assignee',
      (WidgetTester tester) async {
    final task = TaskItem(
      taskId: 't1',
      title: 'Sprint Planning',
      description: 'Review backlog',
      startAt: DateTime(2026, 12, 10, 9, 0),
      endAt: DateTime(2026, 12, 10, 10, 0),
      type: TaskType.assigned,
      status: TaskStatus.pending,
      ownerId: 'u1',
      creatorId: 'lead1',
      assigneeId: 'u1',
      assigneeName: 'Sam',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: TaskCard(
            task: task,
            showAssignee: true,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Sprint Planning'), findsOneWidget);
    expect(find.text('Assigned'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
  });

  testWidgets('TaskCard displays personal task label and completed status',
      (WidgetTester tester) async {
    final task = TaskItem(
      taskId: 't2',
      title: 'Gym Workout',
      description: 'Leg day',
      startAt: DateTime(2026, 12, 11, 18, 0),
      endAt: DateTime(2026, 12, 11, 19, 0),
      type: TaskType.personal,
      status: TaskStatus.completed,
      ownerId: 'u1',
      creatorId: 'u1',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: TaskCard(
            task: task,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Gym Workout'), findsOneWidget);
    expect(find.text('Personal'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
  });

  testWidgets('TaskForm validates empty title and submits valid data',
      (WidgetTester tester) async {
    TaskFormData? submitted;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: TaskForm(
            submitLabel: 'Save Task',
            initialStartAt: DateTime(2026, 12, 12, 9, 0),
            initialEndAt: DateTime(2026, 12, 12, 10, 0),
            onSubmit: (data) async {
              submitted = data;
            },
          ),
        ),
      ),
    );

    // Submit without title -> validation error
    await tester.ensureVisible(find.text('Save Task'));
    await tester.tap(find.text('Save Task'));
    await tester.pumpAndSettle();
    expect(submitted, isNull);

    // Enter title and submit
    await tester.enterText(
      find.byType(TextFormField).first,
      'Write Unit Tests',
    );
    await tester.ensureVisible(find.text('Save Task'));
    await tester.tap(find.text('Save Task'));
    await tester.pumpAndSettle();
    expect(submitted, isNotNull);
    expect(submitted!.title, 'Write Unit Tests');
  });

  testWidgets('NewPersonalTaskSheet renders title, priority pills, and CTA',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: NewPersonalTaskSheet(
              initialDate: DateTime(2026, 12, 7),
            ),
          ),
        ),
      ),
    );

    expect(find.text('New Personal Task'), findsOneWidget);
    expect(find.text('What needs to get done?'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Urgent'), findsOneWidget);
    expect(find.text('Create Personal Task'), findsOneWidget);
  });

  test('normalizeDay and CalendarState.tasksForDay group tasks by calendar day',
      () {
    final day = DateTime(2026, 12, 15, 14, 30);
    final normalized = normalizeDay(day);
    expect(normalized, DateTime(2026, 12, 15));

    final task = TaskItem(
      taskId: 't3',
      title: 'Release Check',
      description: '',
      startAt: day,
      endAt: DateTime(2026, 12, 15, 15, 30),
      type: TaskType.personal,
      status: TaskStatus.pending,
      ownerId: 'u1',
      creatorId: 'u1',
    );

    final state = CalendarState(
      focusedMonth: DateTime(2026, 12, 1),
      selectedDay: normalized,
      tasksByDay: {
        normalized: [task],
      },
    );

    expect(state.tasksForDay(DateTime(2026, 12, 15, 23, 59)), hasLength(1));
    expect(state.tasksForDay(DateTime(2026, 12, 16)), isEmpty);
  });

  test('parseMeetingUrl normalizes protocol and detects platforms', () {
    final meet = parseMeetingUrl('meet.google.com/abc-defg-hij');
    expect(meet, isNotNull);
    expect(meet!.normalizedUrl, 'https://meet.google.com/abc-defg-hij');
    expect(meet.platformName, 'Google Meet');

    final zoom = parseMeetingUrl('https://us05web.zoom.us/j/123456');
    expect(zoom?.platformName, 'Zoom');

    final teams = parseMeetingUrl('https://teams.microsoft.com/l/meetup-join/123');
    expect(teams?.platformName, 'MS Teams');

    final custom = parseMeetingUrl('https://call.company.io/standup');
    expect(custom?.platformName, 'Meeting Link');

    expect(parseMeetingUrl('not a url'), isNull);
  });

  testWidgets('MeetingCard renders title, platform badge, time, and Join button',
      (WidgetTester tester) async {
    final meeting = TaskItem(
      taskId: 'm1',
      title: 'Weekly Sprint Sync',
      description: 'Sprint review',
      startAt: DateTime.now().add(const Duration(hours: 1)),
      endAt: DateTime.now().add(const Duration(hours: 2)),
      type: TaskType.meeting,
      status: TaskStatus.pending,
      ownerId: 'lead1',
      creatorId: 'lead1',
      meetingUrl: 'https://zoom.us/j/123456',
      platformName: 'Zoom',
      audienceType: AudienceType.all,
      attendeeIds: const ['lead1', 'mem1'],
      attendeeNames: const ['lead1', 'Prithivi'],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: MeetingCard(
            meeting: meeting,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Weekly Sprint Sync'), findsOneWidget);
    expect(find.text('Zoom'), findsOneWidget);
    expect(find.text('Join'), findsOneWidget);
  });

  test('notificationIdFor generates deterministic positive IDs per task and slot', () {
    final id1 = NotificationSchedulerService.notificationIdFor('task-1', NotificationSlot.start);
    final id2 = NotificationSchedulerService.notificationIdFor('task-1', NotificationSlot.start);
    final id3 = NotificationSchedulerService.notificationIdFor('task-1', NotificationSlot.deadline);

    expect(id1, equals(id2));
    expect(id1, isNot(equals(id3)));
    expect(id1, greaterThanOrEqualTo(0));
  });

  testWidgets('MeetingCard hides Join and shows Ended badge when meeting has ended',
      (WidgetTester tester) async {
    final endedMeeting = TaskItem(
      taskId: 'm2',
      title: 'Past Retro',
      description: '',
      startAt: DateTime(2020, 1, 1, 10, 0),
      endAt: DateTime(2020, 1, 1, 10, 30),
      type: TaskType.meeting,
      status: TaskStatus.pending,
      ownerId: 'lead1',
      creatorId: 'lead1',
      meetingUrl: 'https://zoom.us/j/123456',
      platformName: 'Zoom',
      audienceType: AudienceType.all,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: MeetingCard(
            meeting: endedMeeting,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Past Retro'), findsOneWidget);
    expect(find.text('Join'), findsNothing);
    expect(find.text('Ended'), findsOneWidget);
  });

  testWidgets('NotificationsAlertsSheet renders toggles without Test Notification button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NotificationsAlertsSheet(
            alerts: [],
            allItems: [],
            isLead: true,
          ),
        ),
      ),
    );

    expect(find.text('Notifications & Alerts'), findsOneWidget);
    expect(find.text('Task Start Reminders'), findsOneWidget);
    expect(find.text('Deadline Warnings'), findsOneWidget);
    expect(find.text('Meeting Alerts (15m & Start)'), findsOneWidget);
    expect(find.text('Send Test Notification'), findsNothing);
  });
}
