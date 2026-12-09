import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/task.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/meeting_card.dart';
import '../../widgets/new_personal_task_sheet.dart';
import '../../widgets/stickers.dart';
import '../../widgets/task_card.dart';

class TeamAssignedTasksScreen extends ConsumerStatefulWidget {
  const TeamAssignedTasksScreen({super.key});

  @override
  ConsumerState<TeamAssignedTasksScreen> createState() => _TeamAssignedTasksScreenState();
}

class _TeamAssignedTasksScreenState extends ConsumerState<TeamAssignedTasksScreen> {
  static final _rangeFmt = DateFormat('MMM d');
  TaskStatus? _statusFilter;
  bool _showPersonalTab = false;

  Future<void> _togglePersonalComplete(TaskItem task) async {
    final nextStatus = task.isCompleted ? TaskStatus.pending : TaskStatus.completed;
    try {
      await ref.read(taskRepositoryProvider).updateTask(task.taskId, status: nextStatus);
      await ref.read(calendarProvider.notifier).refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(teamAssignedFilterProvider);
    final membersAsync = ref.watch(teamMembersProvider);
    final tasksAsync = ref.watch(teamAssignedTasksProvider);
    final theme = Theme.of(context);

    final members = (membersAsync.valueOrNull ?? const [])
        .where((u) => !u.isTeamLead)
        .toList();

    final calendarState = ref.watch(calendarProvider);
    final personalTasks = calendarState.allTasks
        .where((t) => t.isPersonal && !t.isMeeting)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(_showPersonalTab ? 'Personal Tasks' : 'Team Tasks'),
      ),
      body: WorkodoBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('Assigned Tasks'),
                    icon: Icon(Icons.assignment_ind_outlined, size: 18),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text('Personal Tasks'),
                    icon: Icon(Icons.checklist_rounded, size: 18),
                  ),
                ],
                selected: {_showPersonalTab},
                onSelectionChanged: (sel) => setState(() => _showPersonalTab = sel.first),
              ),
            ),
            if (_showPersonalTab)
              Expanded(
                child: personalTasks.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const EmptyTasksSticker(size: 88),
                            const SizedBox(height: 12),
                            Text(
                              'No personal tasks yet',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: AppTheme.inkMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => ref.read(calendarProvider.notifier).refresh(),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                          itemCount: personalTasks.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final task = personalTasks[index];
                            return TaskCard(
                              task: task,
                              onToggleComplete: () => _togglePersonalComplete(task),
                              onTap: () => context.push('/tasks/${task.taskId}', extra: task),
                            );
                          },
                        ),
                      ),
              )
            else ...[
              Container(
                color: Colors.white.withValues(alpha: 0.92),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: members.any((m) => m.userId == filter.memberId)
                              ? filter.memberId
                              : null,
                          decoration: const InputDecoration(
                            labelText: 'Filter by Member',
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('All Members'),
                            ),
                            ...members.map(
                              (m) => DropdownMenuItem<String?>(
                                value: m.userId,
                                child: Text(m.name),
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            ref.read(teamAssignedFilterProvider.notifier).state = val == null
                                ? filter.copyWith(clearMember: true)
                                : filter.copyWith(memberId: val);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: () async {
                          final picked = await showDateRangePicker(
                            context: context,
                            initialDateRange: DateTimeRange(
                              start: filter.from,
                              end: filter.to,
                            ),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            ref.read(teamAssignedFilterProvider.notifier).state =
                                filter.copyWith(from: picked.start, to: picked.end);
                          }
                        },
                        icon: const Icon(Icons.date_range_outlined, size: 18),
                        label: Text(
                          '${_rangeFmt.format(filter.from)} - ${_rangeFmt.format(filter.to)}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: tasksAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(err.toString(), textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => ref.invalidate(teamAssignedTasksProvider),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (tasks) {
                  if (tasks.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const EmptyTasksSticker(size: 96),
                            const SizedBox(height: 14),
                            Text(
                              'No assigned tasks in this range',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final pendingCount =
                      tasks.where((t) => t.status == TaskStatus.pending).length;
                  final inProgressCount =
                      tasks.where((t) => t.status == TaskStatus.inProgress).length;
                  final completedCount =
                      tasks.where((t) => t.status == TaskStatus.completed).length;

                  final filteredTasks = _statusFilter == null
                      ? tasks
                      : tasks.where((t) => t.status == _statusFilter).toList();

                  // Group assigned tasks by member name
                  final grouped = <String, List<TaskItem>>{};
                  for (final t in filteredTasks) {
                    final key = t.isMeeting
                        ? 'Team Meetings'
                        : (t.assigneeName ?? 'Unassigned');
                    grouped.putIfAbsent(key, () => []).add(t);
                  }
                  final groupEntries = grouped.entries.toList()
                    ..sort((a, b) => a.key.compareTo(b.key));

                  final notDoneCount = tasks.length - completedCount;

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(teamAssignedTasksProvider);
                      await ref.read(teamAssignedTasksProvider.future);
                    },
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.yellowBorder),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Team Progress',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Row(
                                children: [
                                  StickerBadge(
                                    label: 'Done: $completedCount',
                                    color: AppTheme.completedBadge,
                                    icon: Icons.check_circle_rounded,
                                    filled: true,
                                  ),
                                  const SizedBox(width: 8),
                                  StickerBadge(
                                    label: 'Not Done: $notDoneCount',
                                    color: AppTheme.priorityHigh,
                                    icon: Icons.pending_actions_rounded,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ChoiceChip(
                                label: Text('All (${tasks.length})'),
                                selected: _statusFilter == null,
                                onSelected: (_) => setState(() => _statusFilter = null),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: Text('Pending ($pendingCount)'),
                                selected: _statusFilter == TaskStatus.pending,
                                onSelected: (_) =>
                                    setState(() => _statusFilter = TaskStatus.pending),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: Text('In Progress ($inProgressCount)'),
                                selected: _statusFilter == TaskStatus.inProgress,
                                onSelected: (_) =>
                                    setState(() => _statusFilter = TaskStatus.inProgress),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: Text('Completed ($completedCount)'),
                                selected: _statusFilter == TaskStatus.completed,
                                onSelected: (_) =>
                                    setState(() => _statusFilter = TaskStatus.completed),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (groupEntries.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: Text(
                                'No ${_statusFilter?.label.toLowerCase() ?? ''} tasks',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ),
                          )
                        else
                          ...groupEntries.map((entry) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.person_outline,
                                        size: 18,
                                        color: AppTheme.inkDark,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        entry.key,
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.inkDark,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      StickerBadge(
                                        label: '${entry.value.length}',
                                        color: AppTheme.assignedBadge,
                                      ),
                                    ],
                                  ),
                                ),
                                ...entry.value.asMap().entries.map(
                                  (item) => AnimatedStaggerEntry(
                                    index: item.key,
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.only(left: 4, bottom: 4),
                                            child: Text(
                                              DateFormat('EEE, MMM d').format(item.value.startAt),
                                              style: theme.textTheme.labelSmall?.copyWith(
                                                color: const Color(0xFFB45309),
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          if (item.value.isMeeting)
                                            MeetingCard(
                                              meeting: item.value,
                                              onTap: () => context.push(
                                                '/tasks/${item.value.taskId}',
                                                extra: item.value,
                                              ),
                                            )
                                          else
                                            TaskCard(
                                              task: item.value,
                                              showAssignee: true,
                                              onTap: () => context.push(
                                                '/tasks/${item.value.taskId}',
                                                extra: item.value,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            );
                          }),
                      ],
                    ),
                  );
                },
              ),
            ),
            ],
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_showPersonalTab) {
            showNewPersonalTaskSheet(context, personalOnly: true);
          } else {
            context.push('/team/assign');
          }
        },
        icon: Icon(_showPersonalTab ? Icons.add_rounded : Icons.add_task),
        label: Text(_showPersonalTab ? 'New Personal Task' : 'Assign Task'),
      ),
    );
  }
}
