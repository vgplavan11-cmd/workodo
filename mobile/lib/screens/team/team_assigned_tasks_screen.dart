import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../models/task.dart';
import '../../providers/team_provider.dart';
import '../../widgets/task_card.dart';

class TeamAssignedTasksScreen extends ConsumerWidget {
  const TeamAssignedTasksScreen({super.key});

  static final _rangeFmt = DateFormat('MMM d');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(teamAssignedFilterProvider);
    final membersAsync = ref.watch(teamMembersProvider);
    final tasksAsync = ref.watch(teamAssignedTasksProvider);
    final theme = Theme.of(context);

    final members = (membersAsync.valueOrNull ?? const [])
        .where((u) => !u.isTeamLead)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Assigned Tasks'),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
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
                      label: Text('${_rangeFmt.format(filter.from)} - ${_rangeFmt.format(filter.to)}'),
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
                          Icon(Icons.assignment_outlined, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text(
                            'No assigned tasks in this range',
                            style: theme.textTheme.bodyLarge?.copyWith(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // Group assigned tasks by member name
                final grouped = <String, List<TaskItem>>{};
                for (final t in tasks) {
                  final key = t.assigneeName ?? 'Unassigned';
                  grouped.putIfAbsent(key, () => []).add(t);
                }
                final groupEntries = grouped.entries.toList()
                  ..sort((a, b) => a.key.compareTo(b.key));

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(teamAssignedTasksProvider);
                    await ref.read(teamAssignedTasksProvider.future);
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: groupEntries.length,
                    itemBuilder: (context, groupIndex) {
                      final entry = groupEntries[groupIndex];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Icon(Icons.person_outline,
                                    size: 18, color: theme.colorScheme.primary),
                                const SizedBox(width: 6),
                                Text(
                                  entry.key,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '(${entry.value.length})',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...entry.value.map(
                            (task) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(left: 4, bottom: 4),
                                    child: Text(
                                      DateFormat('EEE, MMM d').format(task.startAt),
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                  TaskCard(
                                    task: task,
                                    onTap: () => context.push('/tasks/${task.taskId}', extra: task),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/team/assign'),
        icon: const Icon(Icons.add_task),
        label: const Text('Assign Task'),
      ),
    );
  }
}
