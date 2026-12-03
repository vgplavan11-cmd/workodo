import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/task.dart';
import '../../providers/calendar_provider.dart';
import '../../widgets/task_form.dart';

class EditPersonalTaskScreen extends ConsumerStatefulWidget {
  const EditPersonalTaskScreen({
    super.key,
    required this.taskId,
    this.initialTask,
  });

  final String taskId;
  final TaskItem? initialTask;

  @override
  ConsumerState<EditPersonalTaskScreen> createState() => _EditPersonalTaskScreenState();
}

class _EditPersonalTaskScreenState extends ConsumerState<EditPersonalTaskScreen> {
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Personal Task'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _task == null
                  ? const Center(child: Text('Task not found'))
                  : TaskForm(
                      submitLabel: 'Save Changes',
                      initialTitle: _task!.title,
                      initialDescription: _task!.description,
                      initialStartAt: _task!.startAt,
                      initialEndAt: _task!.endAt,
                      initialPriority: _task!.priority,
                      initialAlertBeforeMinutes: _task!.alertBeforeMinutes,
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
                            );
                        await ref.read(calendarProvider.notifier).refresh();
                        if (context.mounted) {
                          context.pop(updated);
                        }
                      },
                    ),
    );
  }
}
