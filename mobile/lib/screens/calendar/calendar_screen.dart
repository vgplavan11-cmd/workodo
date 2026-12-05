import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/theme/app_theme.dart';
import '../../models/task.dart';
import '../../providers/auth_provider.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/stickers.dart';
import '../../widgets/task_card.dart';

enum _TaskListFilter { all, pending, inProgress, dueSoon, highPriority, completed }

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  static final _selectedDateFmt = DateFormat('EEEE, MMMM d, yyyy');
  static final _shortDateFmt = DateFormat('EEE, MMM d');

  bool _isListView = false;
  _TaskListFilter _listFilter = _TaskListFilter.all;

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
            .where((t) => t.priority == TaskPriority.high || t.priority == TaskPriority.urgent)
            .toList();
      case _TaskListFilter.completed:
        return tasks.where((t) => t.isCompleted).toList();
    }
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

  void _showAlertsSheet(BuildContext context, List<TaskItem> alerts, bool isLead) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppTheme.background,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.notifications_active_rounded, color: AppTheme.priorityHigh),
                  const SizedBox(width: 8),
                  Text(
                    'Deadline Alerts (${alerts.length})',
                    style: Theme.of(sheetCtx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (alerts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Column(
                      children: [
                        EmptyTasksSticker(size: 76),
                        SizedBox(height: 10),
                        Text('No upcoming deadlines or overdue tasks!'),
                      ],
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: alerts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final task = alerts[index];
                      return TaskCard(
                        task: task,
                        showAssignee: isLead && task.isAssigned,
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          context.push('/tasks/${task.taskId}', extra: task);
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final calendar = ref.watch(calendarProvider);
    final notifier = ref.read(calendarProvider.notifier);
    final selectedTasks = calendar.tasksForDay(calendar.selectedDay);
    final allTasks = _applyFilter(calendar.allTasks);
    final alertTasks = calendar.alertTasks;
    final theme = Theme.of(context);
    final isLead = auth.isTeamLead;

    final visibleTasks = _isListView ? allTasks : selectedTasks;
    final pendingCount = calendar.allTasks.where((t) => !t.isCompleted).length;
    final doneCount = calendar.allTasks.where((t) => t.isCompleted).length;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';
    final firstName = (auth.user?.name ?? 'User').split(' ').first;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.inkDark,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.task_alt_rounded,
                color: AppTheme.yellowBright,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Workodo',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                tooltip: 'Deadline Alerts',
                onPressed: () => _showAlertsSheet(context, alertTasks, isLead),
              ),
              if (alertTasks.isNotEmpty)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppTheme.priorityUrgent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${alertTasks.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (isLead) ...[
            IconButton(
              icon: const Icon(Icons.assignment_ind_outlined),
              tooltip: 'Team Assigned Tasks',
              onPressed: () => context.push('/team/assigned'),
            ),
            IconButton(
              icon: const Icon(Icons.group_outlined),
              tooltip: 'Team Members',
              onPressed: () => context.push('/team/members'),
            ),
          ],
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Profile',
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: WorkodoBackground(
        child: RefreshIndicator(
          onRefresh: () => notifier.refresh(),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: AnimatedStaggerEntry(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1F2937), Color(0xFF111827)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.inkDark.withValues(alpha: 0.16),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$greeting, $firstName',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isLead ? 'Team Leader Workspace' : 'Personal & Assigned Tasks',
                                  style: TextStyle(
                                    color: AppTheme.yellowBright.withValues(alpha: 0.9),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _StatPill(
                            value: '$pendingCount',
                            label: 'Open',
                            color: AppTheme.yellowBright,
                            textColor: AppTheme.inkDark,
                          ),
                          const SizedBox(width: 8),
                          _StatPill(
                            value: '$doneCount',
                            label: 'Done',
                            color: AppTheme.completedBadge,
                            textColor: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (alertTasks.isNotEmpty)
              SliverToBoxAdapter(
                child: AnimatedStaggerEntry(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: InkWell(
                      onTap: () => _showAlertsSheet(context, alertTasks, isLead),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFEF08A), Color(0xFFFDE047)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.yellowPrimary, width: 1.3),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.yellowPrimary.withValues(alpha: 0.18),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.75),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.alarm_on_rounded,
                                color: AppTheme.priorityUrgent,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${alertTasks.length} Deadline Alert${alertTasks.length == 1 ? '' : 's'}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.inkDark,
                                    ),
                                  ),
                                  Text(
                                    'Next: ${alertTasks.first.title} (${alertTasks.first.deadlineAlertText})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: AppTheme.inkDark),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (isLead)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/team/assigned'),
                          icon: const Icon(Icons.view_agenda_outlined, size: 18),
                          label: const Text('Team Schedule'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/team/members'),
                          icon: const Icon(Icons.people_outline, size: 18),
                          label: const Text('Team Members'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Calendar'),
                      icon: Icon(Icons.calendar_month_rounded, size: 18),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text(isLead ? 'List View' : 'To-Do List'),
                      icon: Icon(
                        isLead ? Icons.format_list_bulleted_rounded : Icons.checklist_rounded,
                        size: 18,
                      ),
                    ),
                  ],
                  selected: {_isListView},
                  onSelectionChanged: (selection) {
                    setState(() => _isListView = selection.first);
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: !_isListView
                      ? Container(
                          key: const ValueKey('calendar_view'),
                          margin: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppTheme.yellowBorder, width: 1.3),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.yellowPrimary.withValues(alpha: 0.10),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: TableCalendar<TaskItem>(
                            firstDay: DateTime(2020, 1, 1),
                            lastDay: DateTime(2035, 12, 31),
                            focusedDay: calendar.focusedMonth,
                            selectedDayPredicate: (day) => isSameDay(day, calendar.selectedDay),
                            eventLoader: (day) => calendar.tasksForDay(day),
                            calendarFormat: CalendarFormat.month,
                            availableCalendarFormats: const {CalendarFormat.month: 'Month'},
                            startingDayOfWeek: StartingDayOfWeek.monday,
                            headerStyle: const HeaderStyle(
                              formatButtonVisible: false,
                              titleCentered: true,
                              titleTextStyle: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            calendarStyle: CalendarStyle(
                              todayDecoration: const BoxDecoration(
                                color: AppTheme.yellowSoft,
                                shape: BoxShape.circle,
                              ),
                              todayTextStyle: const TextStyle(
                                color: Color(0xFFB45309),
                                fontWeight: FontWeight.bold,
                              ),
                              selectedDecoration: const BoxDecoration(
                                color: AppTheme.yellowBright,
                                shape: BoxShape.circle,
                              ),
                              selectedTextStyle: const TextStyle(
                                color: AppTheme.inkDark,
                                fontWeight: FontWeight.w800,
                              ),
                              markerDecoration: const BoxDecoration(
                                color: AppTheme.personalBadge,
                                shape: BoxShape.circle,
                              ),
                              markersMaxCount: 3,
                            ),
                            onDaySelected: (selectedDay, focusedDay) {
                              notifier.selectDay(selectedDay, focusedDay);
                            },
                            onPageChanged: (focusedDay) {
                              notifier.loadMonth(focusedDay);
                            },
                          ),
                        )
                      : Column(
                          key: const ValueKey('list_filters'),
                          children: [
                            if (!isLead && calendar.allTasks.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppTheme.yellowBorder),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text(
                                            'To-Do Progress',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            '$doneCount of ${calendar.allTasks.length} completed',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          value: calendar.allTasks.isEmpty
                                              ? 0
                                              : doneCount / calendar.allTasks.length,
                                          minHeight: 8,
                                          backgroundColor: AppTheme.yellowSoft,
                                          color: AppTheme.completedBadge,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                              child: Row(
                                children: [
                                  _filterChip(
                                    _TaskListFilter.all,
                                    'All (${calendar.allTasks.length})',
                                  ),
                                  const SizedBox(width: 8),
                                  _filterChip(_TaskListFilter.pending, 'Pending'),
                                  const SizedBox(width: 8),
                                  _filterChip(_TaskListFilter.inProgress, 'In Progress'),
                                  const SizedBox(width: 8),
                                  _filterChip(_TaskListFilter.dueSoon, 'Due Soon'),
                                  const SizedBox(width: 8),
                                  _filterChip(_TaskListFilter.highPriority, 'High / Urgent'),
                                  const SizedBox(width: 8),
                                  _filterChip(_TaskListFilter.completed, 'Completed'),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _isListView
                            ? 'Tasks (${DateFormat('MMMM yyyy').format(calendar.focusedMonth)})'
                            : _selectedDateFmt.format(calendar.selectedDay),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (calendar.isLoading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ),
            ),
            if (calendar.error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Card(
                    color: theme.colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              calendar.error!,
                              style: TextStyle(color: theme.colorScheme.onErrorContainer),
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
              ),
            if (visibleTasks.isEmpty && !calendar.isLoading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const EmptyTasksSticker(size: 100),
                        const SizedBox(height: 14),
                        Text(
                          _isListView
                              ? 'No tasks match this filter'
                              : 'No tasks scheduled for this day',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                sliver: SliverList.separated(
                  itemCount: visibleTasks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final task = visibleTasks[index];
                    return AnimatedStaggerEntry(
                      index: index,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isListView)
                            Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 4),
                              child: Text(
                                _shortDateFmt.format(task.startAt),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: const Color(0xFFB45309),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          TaskCard(
                            task: task,
                            showAssignee: isLead && task.isAssigned,
                            onToggleComplete: (task.isPersonal || !isLead)
                                ? () => _toggleTaskComplete(task)
                                : null,
                            onTap: () => context.push('/tasks/${task.taskId}', extra: task),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/tasks/create-personal', extra: calendar.selectedDay),
        icon: const Icon(Icons.add),
        label: const Text('Personal Task'),
      ),
    );
  }

  Widget _filterChip(_TaskListFilter filter, String label) {
    final selected = _listFilter == filter;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _listFilter = filter),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.value,
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String value;
  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: textColor,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: textColor.withValues(alpha: 0.85),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
