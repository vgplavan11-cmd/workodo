import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/task.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/task_form.dart';

class EditAssignedTaskScreen extends ConsumerStatefulWidget {
  const EditAssignedTaskScreen({
    super.key,
    required this.taskId,
    this.initialTask,
  });

  final String taskId;
  final TaskItem? initialTask;

  @override
  ConsumerState<EditAssignedTaskScreen> createState() => _EditAssignedTaskScreenState();
}

class _EditAssignedTaskScreenState extends ConsumerState<EditAssignedTaskScreen> {
  TaskItem? _task;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _task = widget.initialTask;
    if (_task == null) {
      _loadTask();
    }
  }

  Future<void> _loadTask() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fetched = await ref.read(taskRepositoryProvider).getTaskById(widget.taskId);
      if (mounted) {
        setState(() {
          _task = fetched;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(teamMembersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Assigned Task'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _task == null
                  ? const Center(child: Text('Task not found'))
                  : membersAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Center(child: Text(err.toString())),
                      data: (users) {
                        final members = users.where((u) => !u.isTeamLead).toList();
                        return TaskForm(
                          submitLabel: 'Save Changes',
                          showAssigneePicker: true,
                          members: members,
                          initialTitle: _task!.title,
                          initialDescription: _task!.description,
                          initialStartAt: _task!.startAt,
                          initialEndAt: _task!.endAt,
                          initialPriority: _task!.priority,
                          initialAlertBeforeMinutes: _task!.alertBeforeMinutes,
                          initialAssigneeId: _task!.assigneeId,
                          onSubmit: (data) async {
                            final updated = await ref.read(taskRepositoryProvider).updateTask(
                                  _task!.taskId,
                                  title: data.title,
                                  description: data.description,
                                  startAt: data.startAt,
                                  endAt: data.endAt,
                                  priority: data.priority,
                                  alertBeforeMinutes: data.alertBeforeMinutes,
                                  clearAlert: data.alertBeforeMinutes == null,
                                  assigneeId: data.assigneeId,
                                );
                            await ref.read(calendarProvider.notifier).refresh();
                            ref.invalidate(teamAssignedTasksProvider);
                            if (context.mounted) {
                              context.pop(updated);
                            }
                          },
                        );
                      },
                    ),
    );
  }
}
