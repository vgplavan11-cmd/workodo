import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/task.dart';
import '../../providers/calendar_provider.dart';
import '../../widgets/task_form.dart';

class CreatePersonalTaskScreen extends ConsumerWidget {
  const CreatePersonalTaskScreen({super.key, this.initialDate});

  final DateTime? initialDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baseDate = initialDate ?? ref.read(calendarProvider).selectedDay;
    final startAt = DateTime(baseDate.year, baseDate.month, baseDate.day, 9, 0);
    final endAt = startAt.add(const Duration(hours: 1));

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Personal Task'),
      ),
      body: TaskForm(
        submitLabel: 'Create Personal Task',
        initialStartAt: startAt,
        initialEndAt: endAt,
        onSubmit: (data) async {
          await ref.read(taskRepositoryProvider).createTask(
                title: data.title,
                description: data.description,
                startAt: data.startAt,
                endAt: data.endAt,
                type: TaskType.personal,
                priority: data.priority,
                alertBeforeMinutes: data.alertBeforeMinutes,
              );
          await ref.read(calendarProvider.notifier).refresh();
          if (context.mounted) {
            context.pop();
          }
        },
      ),
    );
  }
}
