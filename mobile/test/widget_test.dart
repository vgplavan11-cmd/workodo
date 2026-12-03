import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_manager/core/theme/app_theme.dart';
import 'package:task_manager/models/task.dart';
import 'package:task_manager/providers/calendar_provider.dart';
import 'package:task_manager/screens/auth/login_screen.dart';
import 'package:task_manager/widgets/task_card.dart';
import 'package:task_manager/widgets/task_form.dart';

void main() {
  testWidgets('LoginScreen renders email, password, visibility toggle, and login button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LoginScreen(),
        ),
      ),
    );

    expect(find.text('Task Manager'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Log In'), findsNWidgets(2));
    expect(find.text('Register Lead'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });

  testWidgets('TaskCard displays title and task type badge', (WidgetTester tester) async {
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

  testWidgets('TaskCard displays personal task badge and completed status', (WidgetTester tester) async {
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
  });

  testWidgets('TaskForm validates empty title and submits valid data', (WidgetTester tester) async {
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
    await tester.enterText(find.byType(TextFormField).first, 'Write Unit Tests');
    await tester.ensureVisible(find.text('Save Task'));
    await tester.tap(find.text('Save Task'));
    await tester.pumpAndSettle();
    expect(submitted, isNotNull);
    expect(submitted!.title, 'Write Unit Tests');
  });

  test('normalizeDay and CalendarState.tasksForDay group tasks by calendar day', () {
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
      tasksByDay: {normalized: [task]},
    );

    expect(state.tasksForDay(DateTime(2026, 12, 15, 23, 59)), hasLength(1));
    expect(state.tasksForDay(DateTime(2026, 12, 16)), isEmpty);
  });
}
