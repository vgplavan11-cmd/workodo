import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/notifications/notification_scheduler_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/task.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/meeting_card.dart';
import '../../widgets/new_personal_task_sheet.dart';
import '../../widgets/notifications_alerts_sheet.dart';
import '../../widgets/stickers.dart';
import '../../widgets/task_card.dart';

enum _TaskListFilter { all, pending, inProgress, dueSoon, highPriority, completed }

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  static final _shortDateFmt = DateFormat('EEE, MMM d');
  static final _weekdayFmt = DateFormat('EEE');

  bool _isListView = false;
  bool _isMonthExpanded = false;
  bool _isTaskListCollapsed = false;
  _TaskListFilter _listFilter = _TaskListFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        NotificationSchedulerService.instance
            .requestPermissionsWithPrePrompt(context);
      }
    });
  }

  List<TaskItem> _applyFilter(List<TaskItem> tasks) {
    switch (_listFilter) {
      case _TaskListFilter.all:
        return tasks;
      case _TaskListFilter.pending:
        return tasks.where((t) => t.status == TaskStatus.pending).toList();
      case _TaskListFilter.inProgress:
        return tasks.where((t) => t.status == TaskStatus.inProgress).toList();
      case _TaskListFilter.dueSoon:
        return tasks.where((t) => t.isOverdue || t.isDueSoon).toList();
      case _TaskListFilter.highPriority:
        return tasks
            .where(
              (t) =>
                  t.priority == TaskPriority.high ||
                  t.priority == TaskPriority.urgent,
            )
            .toList();
      case _TaskListFilter.completed:
        return tasks.where((t) => t.isCompleted).toList();
    }
  }

  List<DateTime> _weekDaysFor(DateTime selectedDay) {
    // Sunday-first 7-day strip (Sun .. Sat) matching the Tactile Bento design
    final daysFromSunday = selectedDay.weekday % 7;
    final sunday = DateTime(
      selectedDay.year,
      selectedDay.month,
      selectedDay.day - daysFromSunday,
    );
    return List.generate(
      7,
      (i) => DateTime(sunday.year, sunday.month, sunday.day + i),
    );
  }

  Future<void> _toggleTaskComplete(TaskItem task) async {
    final nextStatus =
        task.isCompleted ? TaskStatus.pending : TaskStatus.completed;
    try {
      await ref.read(taskRepositoryProvider).updateTask(
            task.taskId,
            status: nextStatus,
          );
      await ref.read(calendarProvider.notifier).refresh();
      ref.invalidate(teamAssignedTasksProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              nextStatus == TaskStatus.completed
                  ? 'Marked "${task.title}" completed'
                  : 'Reopened "${task.title}"',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final calendar = ref.watch(calendarProvider);
    final notifier = ref.read(calendarProvider.notifier);
    final membersAsync = ref.watch(teamMembersProvider);
    final members = membersAsync.valueOrNull ?? const <AppUser>[];

    final selectedTasks = calendar.tasksForDay(calendar.selectedDay);
    final allTasks = _applyFilter(calendar.allTasks);
    final alertTasks = calendar.alertTasks;
    final theme = Theme.of(context);
    final isLead = auth.isTeamLead;

    final visibleTasks = _isListView ? allTasks : selectedTasks;
    final pendingCount = calendar.allTasks.where((t) => !t.isCompleted).length;
    final doneCount = calendar.allTasks.where((t) => t.isCompleted).length;
    final totalCount = pendingCount + doneCount;
    final progressRatio = totalCount == 0 ? 0.85 : (doneCount / totalCount);

    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';
    final firstName = (auth.user?.name ?? 'User').split(' ').first;
    final weekDays = _weekDaysFor(calendar.selectedDay);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: () => notifier.refresh(),
              child: CustomScrollView(
                slivers: [
                  // Minimalist Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 16, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$greeting, $firstName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    color: AppTheme.navyDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const WorkodoMicroLogo(size: 16),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        isLead
                                            ? 'Team Leader Workspace'
                                            : 'Personal & Assigned Tasks',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: AppTheme.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => showNotificationsAlertsSheet(
                              context,
                              alerts: alertTasks,
                              allItems: calendar.allTasks,
                              isLead: isLead,
                            ),
                            tooltip: 'Notifications & Alerts',
                            icon: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                const Icon(
                                  Icons.notifications_none_rounded,
                                  color: AppTheme.navyDark,
                                  size: 25,
                                ),
                                if (alertTasks.isNotEmpty)
                                  Positioned(
                                    top: 1,
                                    right: 2,
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: AppTheme.priorityUrgent,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppTheme.background,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Asymmetric Bento Grid
                  SliverToBoxAdapter(
                    child: AnimatedStaggerEntry(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: SizedBox(
                          height: 174,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Left Tall Block: Deep Navy Card with Yellow Progress Ring
                              Expanded(
                                flex: 11,
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _isListView = !_isListView),
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppTheme.bentoDark,
                                      borderRadius: BorderRadius.circular(22),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.navyDark
                                              .withValues(alpha: 0.16),
                                          blurRadius: 18,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 96,
                                          height: 96,
                                          child: CustomPaint(
                                            painter: _BentoRingPainter(
                                              progress: progressRatio,
                                            ),
                                            child: Center(
                                              child: Text(
                                                '$pendingCount',
                                                style: AppTheme.tnum(
                                                  const TextStyle(
                                                    fontSize: 32,
                                                    fontWeight: FontWeight.w800,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Open / $doneCount Done',
                                          style: AppTheme.tnum(
                                            TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white
                                                  .withValues(alpha: 0.80),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Right Stacked Blocks
                              Expanded(
                                flex: 12,
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: _BentoRightCard(
                                        title: 'Team Schedule',
                                        onTap: () {
                                          if (isLead) {
                                            context.push('/team/assigned');
                                          } else {
                                            setState(
                                              () => _isListView = !_isListView,
                                            );
                                          }
                                        },
                                        child: _AvatarCluster(
                                          members: members,
                                          maxCount: 3,
                                          fallbackLabels: const ['L1', 'M1', 'M2'],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Expanded(
                                      child: _BentoRightCard(
                                        title: 'Team Members',
                                        onTap: () {
                                          if (isLead) {
                                            context.push('/team/members');
                                          } else {
                                            context.push('/profile');
                                          }
                                        },
                                        child: _AvatarCluster(
                                          members: members,
                                          maxCount: 4,
                                          fallbackLabels: const [
                                            'L1',
                                            'M1',
                                            'M2',
                                            'M3',
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 7 Day Calendar Header + Collapsible Strip / Month Calendar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 14, 8),
                      child: InkWell(
                        onTap: () => setState(
                          () => _isMonthExpanded = !_isMonthExpanded,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    _isMonthExpanded
                                        ? DateFormat('MMMM yyyy')
                                            .format(calendar.focusedMonth)
                                        : '7 Day Calendar',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.navyDark,
                                    ),
                                  ),
                                  if (calendar.isLoading) ...[
                                    const SizedBox(width: 8),
                                    const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppTheme.navyDark,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Icon(
                                _isMonthExpanded
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: AppTheme.navyDark,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  SliverToBoxAdapter(
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: _isMonthExpanded
                          ? Container(
                              margin: const EdgeInsets.fromLTRB(20, 2, 20, 8),
                              padding: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: AppTheme.softShadow,
                              ),
                              child: TableCalendar<TaskItem>(
                                firstDay: DateTime(2020, 1, 1),
                                lastDay: DateTime(2035, 12, 31),
                                focusedDay: calendar.focusedMonth,
                                selectedDayPredicate: (day) =>
                                    isSameDay(day, calendar.selectedDay),
                                eventLoader: (day) => calendar.tasksForDay(day),
                                calendarFormat: CalendarFormat.month,
                                availableCalendarFormats: const {
                                  CalendarFormat.month: 'Month',
                                },
                                startingDayOfWeek: StartingDayOfWeek.sunday,
                                headerStyle: const HeaderStyle(
                                  formatButtonVisible: false,
                                  titleCentered: true,
                                  titleTextStyle: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.navyDark,
                                  ),
                                ),
                                calendarStyle: CalendarStyle(
                                  todayDecoration: const BoxDecoration(
                                    color: AppTheme.yellowSoft,
                                    shape: BoxShape.circle,
                                  ),
                                  todayTextStyle: const TextStyle(
                                    color: AppTheme.navyDark,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  selectedDecoration: const BoxDecoration(
                                    color: AppTheme.yellowBright,
                                    shape: BoxShape.circle,
                                  ),
                                  selectedTextStyle: const TextStyle(
                                    color: AppTheme.navyDark,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  markerDecoration: const BoxDecoration(
                                    color: AppTheme.navyDark,
                                    shape: BoxShape.circle,
                                  ),
                                  markersMaxCount: 3,
                                ),
                                calendarBuilders: CalendarBuilders(
                                  markerBuilder: (context, day, events) {
                                    if (events.isEmpty) return null;
                                    final hasTask = events.any((e) => !e.isMeeting);
                                    final hasMeeting = events.any((e) => e.isMeeting);
                                    return Positioned(
                                      bottom: 4,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (hasTask)
                                            Container(
                                              width: 5,
                                              height: 5,
                                              margin: const EdgeInsets.symmetric(horizontal: 1),
                                              decoration: const BoxDecoration(
                                                color: AppTheme.yellowPrimary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          if (hasMeeting)
                                            Container(
                                              width: 5,
                                              height: 5,
                                              margin: const EdgeInsets.symmetric(horizontal: 1),
                                              decoration: const BoxDecoration(
                                                color: AppTheme.bentoDark,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                                onDaySelected: (selectedDay, focusedDay) {
                                  setState(() => _isListView = false);
                                  notifier.selectDay(selectedDay, focusedDay);
                                },
                                onPageChanged: (focusedDay) {
                                  notifier.loadMonth(focusedDay);
                                },
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: weekDays.map((day) {
                                  final isSelected =
                                      isSameDay(day, calendar.selectedDay);
                                  final dayItems = calendar.tasksForDay(day);
                                  final hasRegularTask =
                                      dayItems.any((t) => !t.isMeeting);
                                  final hasMeeting =
                                      dayItems.any((t) => t.isMeeting);
                                  return Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() => _isListView = false);
                                        notifier.selectDay(day, day);
                                      },
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 9,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppTheme.yellowBright
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          boxShadow: isSelected
                                              ? [
                                                  BoxShadow(
                                                    color: AppTheme.yellowPrimary
                                                        .withValues(alpha: 0.28),
                                                    blurRadius: 10,
                                                    offset: const Offset(0, 4),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              _weekdayFmt.format(day),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: isSelected
                                                    ? FontWeight.w700
                                                    : FontWeight.w600,
                                                color: isSelected
                                                    ? AppTheme.navyDark
                                                    : AppTheme.inkMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              '${day.day}',
                                              style: AppTheme.tnum(
                                                TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: isSelected
                                                      ? FontWeight.w800
                                                      : FontWeight.w700,
                                                  color: AppTheme.navyDark,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            SizedBox(
                                              height: 5,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (hasRegularTask)
                                                    Container(
                                                      width: 4.5,
                                                      height: 4.5,
                                                      margin: const EdgeInsets.symmetric(
                                                        horizontal: 1,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: isSelected
                                                            ? AppTheme.navyDark
                                                            : AppTheme.yellowPrimary,
                                                      ),
                                                    ),
                                                  if (hasMeeting)
                                                    Container(
                                                      width: 4.5,
                                                      height: 4.5,
                                                      margin: const EdgeInsets.symmetric(
                                                        horizontal: 1,
                                                      ),
                                                      decoration: const BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: AppTheme.bentoDark,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                    ),
                  ),

                  // Optional List-View Filter Strip
                  if (_isListView)
                    SliverToBoxAdapter(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 2),
                        child: Row(
                          children: [
                            _filterChip(
                              _TaskListFilter.all,
                              'All (${calendar.allTasks.length})',
                            ),
                            const SizedBox(width: 8),
                            _filterChip(_TaskListFilter.pending, 'Pending'),
                            const SizedBox(width: 8),
                            _filterChip(
                              _TaskListFilter.inProgress,
                              'In Progress',
                            ),
                            const SizedBox(width: 8),
                            _filterChip(_TaskListFilter.dueSoon, 'Due Soon'),
                            const SizedBox(width: 8),
                            _filterChip(
                              _TaskListFilter.highPriority,
                              'High / Urgent',
                            ),
                            const SizedBox(width: 8),
                            _filterChip(_TaskListFilter.completed, 'Completed'),
                          ],
                        ),
                      ),
                    ),

                  // Task List Header with Fold Chevron
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
                      child: InkWell(
                        onTap: () => setState(
                          () => _isTaskListCollapsed = !_isTaskListCollapsed,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _isListView ? 'All Month Tasks' : 'Task List',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.navyDark,
                                ),
                              ),
                              if (!isLead)
                                TextButton.icon(
                                  onPressed: () => showNewPersonalTaskSheet(
                                    context,
                                    initialDate: calendar.selectedDay,
                                    personalOnly: true,
                                  ),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Personal Task'),
                                ),
                              Icon(
                                _isTaskListCollapsed
                                    ? Icons.keyboard_arrow_down_rounded
                                    : Icons.keyboard_arrow_up_rounded,
                                color: AppTheme.navyDark,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  if (calendar.error != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  calendar.error!,
                                  style: TextStyle(
                                    color: theme.colorScheme.onErrorContainer,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => notifier.refresh(),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  if (!_isTaskListCollapsed) ...[
                    if (visibleTasks.isEmpty && !calendar.isLoading)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const EmptyTasksSticker(size: 76),
                                const SizedBox(height: 12),
                                Text(
                                  _isListView
                                      ? 'No tasks match this filter'
                                      : 'No tasks scheduled for this day',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                        sliver: SliverList.separated(
                          itemCount: visibleTasks.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final task = visibleTasks[index];
                            return AnimatedStaggerEntry(
                              index: index,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_isListView)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: 4,
                                        bottom: 4,
                                      ),
                                      child: Text(
                                        _shortDateFmt.format(task.startAt),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.inkMuted,
                                        ),
                                      ),
                                    ),
                                  if (task.isMeeting)
                                    MeetingCard(
                                      meeting: task,
                                      onTap: () => context.push(
                                        '/tasks/${task.taskId}',
                                        extra: task,
                                      ),
                                    )
                                  else
                                    TaskCard(
                                      task: task,
                                      showAssignee: isLead && task.isAssigned,
                                      onToggleComplete:
                                          (task.isPersonal || !isLead)
                                              ? () => _toggleTaskComplete(task)
                                              : null,
                                      onTap: () => context.push(
                                        '/tasks/${task.taskId}',
                                        extra: task,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ] else
                    const SliverToBoxAdapter(child: SizedBox(height: 120)),
                ],
              ),
            ),
          ),

          // Floating Frosted-Glass Dock Navigation
          Positioned(
            left: 20,
            right: 20,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: _FloatingBentoDock(
                isListView: _isListView,
                isLead: isLead,
                onHomeTap: () => setState(() => _isListView = false),
                onScheduleTap: () => setState(() => _isListView = !_isListView),
                onAddTap: () => showNewPersonalTaskSheet(
                  context,
                  initialDate: calendar.selectedDay,
                  meetingOnly: true,
                ),
                onAnalyticsOrTeamTap: () {
                  if (isLead) {
                    context.push('/team/assigned');
                  } else {
                    setState(() => _isListView = true);
                  }
                },
                onProfileTap: () => context.push('/profile'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(_TaskListFilter filter, String label) {
    final selected = _listFilter == filter;
    return GestureDetector(
      onTap: () => setState(() => _listFilter = filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppTheme.navyDark : AppTheme.inputFill,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppTheme.inkMuted,
          ),
        ),
      ),
    );
  }
}

class _BentoRingPainter extends CustomPainter {
  const _BentoRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 10.0;
    final radius = (size.width - strokeWidth) / 2;

    // Subtle track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    // Highlight yellow arc
    final sweep = (progress.clamp(0.12, 1.0)) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = AppTheme.yellowBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _BentoRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _BentoRightCard extends StatelessWidget {
  const _BentoRightCard({
    required this.title,
    required this.onTap,
    required this.child,
  });

  final String title;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navyDark,
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AvatarCluster extends StatelessWidget {
  const _AvatarCluster({
    required this.members,
    required this.maxCount,
    required this.fallbackLabels,
  });

  final List<AppUser> members;
  final int maxCount;
  final List<String> fallbackLabels;

  static const _avatarColors = [
    Color(0xFF0F172A),
    Color(0xFF334155),
    Color(0xFFD97706),
    Color(0xFF0284C7),
  ];

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final labels = members.isNotEmpty
        ? members.take(maxCount).map((m) => _initials(m.name)).toList()
        : fallbackLabels.take(maxCount).toList();

    return SizedBox(
      height: 30,
      child: Stack(
        children: [
          for (int i = 0; i < labels.length; i++)
            Positioned(
              left: i * 21.0,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _avatarColors[i % _avatarColors.length],
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Center(
                  child: Text(
                    labels[i],
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FloatingBentoDock extends StatelessWidget {
  const _FloatingBentoDock({
    required this.isListView,
    required this.isLead,
    required this.onHomeTap,
    required this.onScheduleTap,
    required this.onAddTap,
    required this.onAnalyticsOrTeamTap,
    required this.onProfileTap,
  });

  final bool isListView;
  final bool isLead;
  final VoidCallback onHomeTap;
  final VoidCallback onScheduleTap;
  final VoidCallback onAddTap;
  final VoidCallback onAnalyticsOrTeamTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.navyDark.withValues(alpha: 0.09),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _DockIcon(
                    icon: Icons.home_rounded,
                    active: !isListView,
                    tooltip: 'Dashboard',
                    onTap: onHomeTap,
                  ),
                  _DockIcon(
                    icon: Icons.schedule_rounded,
                    active: isListView,
                    tooltip: 'Task List',
                    onTap: onScheduleTap,
                  ),
                  if (isLead) const SizedBox(width: 56),
                  _DockIcon(
                    icon: Icons.trending_up_rounded,
                    active: false,
                    tooltip: isLead ? 'Team Schedule' : 'All Tasks',
                    onTap: onAnalyticsOrTeamTap,
                  ),
                  _DockIcon(
                    icon: Icons.person_outline_rounded,
                    active: false,
                    tooltip: 'Profile',
                    onTap: onProfileTap,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (isLead)
          Positioned(
            top: -12,
            child: GestureDetector(
              onTap: onAddTap,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.yellowBright,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.yellowPrimary.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: AppTheme.navyDark,
                  size: 28,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DockIcon extends StatelessWidget {
  const _DockIcon({
    required this.icon,
    required this.active,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(
        icon,
        size: 23,
        color: active ? AppTheme.navyDark : AppTheme.inkMuted,
      ),
    );
  }
}
