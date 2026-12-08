import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/notifications/notification_scheduler_service.dart';
import '../models/task.dart';
import '../repositories/task_repository.dart';
import 'auth_provider.dart';

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepository(client: ref.watch(dioClientProvider));
});

DateTime normalizeDay(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

class CalendarState {
  CalendarState({
    required this.focusedMonth,
    required this.selectedDay,
    this.tasksByDay = const {},
    this.isLoading = false,
    this.error,
  });

  final DateTime focusedMonth;
  final DateTime selectedDay;
  final Map<DateTime, List<TaskItem>> tasksByDay;
  final bool isLoading;
  final String? error;

  List<TaskItem> tasksForDay(DateTime day) => tasksByDay[normalizeDay(day)] ?? const [];

  List<TaskItem> get allTasks {
    final list = <TaskItem>[];
    for (final dayTasks in tasksByDay.values) {
      list.addAll(dayTasks);
    }
    list.sort((a, b) => a.startAt.compareTo(b.startAt));
    return list;
  }

  List<TaskItem> get alertTasks {
    final alerts = allTasks.where((t) => t.isOverdue || t.isDueSoon).toList();
    alerts.sort((a, b) => a.endAt.compareTo(b.endAt));
    return alerts;
  }

  CalendarState copyWith({
    DateTime? focusedMonth,
    DateTime? selectedDay,
    Map<DateTime, List<TaskItem>>? tasksByDay,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return CalendarState(
      focusedMonth: focusedMonth ?? this.focusedMonth,
      selectedDay: selectedDay ?? this.selectedDay,
      tasksByDay: tasksByDay ?? this.tasksByDay,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CalendarNotifier extends StateNotifier<CalendarState> {
  CalendarNotifier(this._repo, {this.currentUserId})
      : super(
          CalendarState(
            focusedMonth: DateTime(DateTime.now().year, DateTime.now().month, 1),
            selectedDay: normalizeDay(DateTime.now()),
          ),
        );

  final TaskRepository _repo;
  final String? currentUserId;

  Future<void> loadMonth(DateTime month) async {
    final monthStart = DateTime(month.year, month.month, 1);
    final monthEnd = DateTime(month.year, month.month + 1, 0);
    // Include adjacent calendar grid days (1 week buffer) so markers around month edges appear cleanly.
    final from = monthStart.subtract(const Duration(days: 7));
    final to = monthEnd.add(const Duration(days: 7));

    state = state.copyWith(
      focusedMonth: monthStart,
      isLoading: true,
      clearError: true,
    );

    try {
      final tasks = await _repo.getCalendarTasks(from: from, to: to);
      final grouped = <DateTime, List<TaskItem>>{};
      for (final task in tasks) {
        final dayKey = normalizeDay(task.startAt);
        grouped.putIfAbsent(dayKey, () => []).add(task);
      }
      for (final list in grouped.values) {
        list.sort((a, b) => a.startAt.compareTo(b.startAt));
      }
      state = state.copyWith(tasksByDay: grouped, isLoading: false);
      try {
        await NotificationSchedulerService.instance.syncAll(
          tasks,
          currentUserId: currentUserId,
        );
      } catch (_) {}
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void selectDay(DateTime selected, DateTime focused) {
    final normalizedSelected = normalizeDay(selected);
    final newMonth = DateTime(focused.year, focused.month, 1);
    final monthChanged =
        newMonth.year != state.focusedMonth.year || newMonth.month != state.focusedMonth.month;

    state = state.copyWith(selectedDay: normalizedSelected, focusedMonth: newMonth);
    if (monthChanged) {
      loadMonth(newMonth);
    }
  }

  Future<void> refresh() async {
    await loadMonth(state.focusedMonth);
  }
}

final calendarProvider = StateNotifierProvider<CalendarNotifier, CalendarState>((ref) {
  final auth = ref.watch(authStateProvider);
  final repo = ref.watch(taskRepositoryProvider);
  final notifier = CalendarNotifier(repo, currentUserId: auth.user?.userId);

  NotificationSchedulerService.instance.onMarkTaskDone = (taskId) async {
    try {
      await repo.updateTask(taskId, status: TaskStatus.completed);
      await notifier.refresh();
    } catch (_) {}
  };
  NotificationSchedulerService.instance.onOpenCalendarDate = (date) {
    notifier.selectDay(date, date);
  };

  if (auth.isAuthenticated) {
    Future.microtask(() => notifier.loadMonth(DateTime.now()));
  }
  return notifier;
});
