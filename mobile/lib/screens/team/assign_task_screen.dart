import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/task.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/task_form.dart';

class AssignTaskScreen extends ConsumerWidget {
  const AssignTaskScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(teamMembersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assign Task'),
      ),
      body: membersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
        data: (users) {
          final members = users.where((u) => !u.isTeamLead).toList();
          if (members.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'No team members available yet. Create a member account first.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.push('/team/members/create'),
                      child: const Text('Add Team Member'),
                    ),
                  ],
                ),
              ),
            );
          }

          final selectedDay = ref.read(calendarProvider).selectedDay;
          final startAt = DateTime(selectedDay.year, selectedDay.month, selectedDay.day, 10, 0);

          return TaskForm(
            submitLabel: 'Assign Task',
            showAssigneePicker: true,
            members: members,
            initialStartAt: startAt,
            initialEndAt: startAt.add(const Duration(hours: 1)),
            onSubmit: (data) async {
              await ref.read(taskRepositoryProvider).createTask(
                    title: data.title,
                    description: data.description,
                    startAt: data.startAt,
                    endAt: data.endAt,
                    type: TaskType.assigned,
                    priority: data.priority,
                    alertBeforeMinutes: data.alertBeforeMinutes,
                    assigneeId: data.assigneeId,
                  );
              await ref.read(calendarProvider.notifier).refresh();
              ref.invalidate(teamAssignedTasksProvider);
              if (context.mounted) {
                context.pop();
              }
            },
          );
        },
      ),
    );
  }
}
