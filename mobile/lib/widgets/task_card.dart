import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/task.dart';
import 'stickers.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    this.showAssignee = false,
  });

  final TaskItem task;
  final VoidCallback onTap;
  final bool showAssignee;

  static final _timeFmt = DateFormat('h:mm a');

  Color _priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return AppTheme.priorityLow;
      case TaskPriority.medium:
        return AppTheme.priorityMedium;
      case TaskPriority.high:
        return AppTheme.priorityHigh;
      case TaskPriority.urgent:
        return AppTheme.priorityUrgent;
    }
  }

  IconData _priorityIcon(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return Icons.spa_rounded;
      case TaskPriority.medium:
        return Icons.bolt_rounded;
      case TaskPriority.high:
        return Icons.local_fire_department_rounded;
      case TaskPriority.urgent:
        return Icons.warning_amber_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAssigned = task.isAssigned;
    final typeColor = isAssigned ? AppTheme.assignedBadge : AppTheme.personalBadge;
    final priorityColor = _priorityColor(task.priority);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 5,
                height: 58,
                decoration: BoxDecoration(
                  color: task.isCompleted ? AppTheme.completedBadge : priorityColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  decoration: task.isCompleted
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        StickerBadge(
                          label: task.type.label,
                          color: typeColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 14, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text(
                          '${_timeFmt.format(task.startAt)} - ${_timeFmt.format(task.endAt)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey.shade700,
                              ),
                        ),
                        if (showAssignee && task.assigneeName != null) ...[
                          const SizedBox(width: 10),
                          Icon(Icons.person_outline, size: 14, color: Colors.grey.shade600),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              task.assigneeName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.grey.shade700,
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        StickerBadge(
                          label: task.priority.label,
                          color: priorityColor,
                          icon: _priorityIcon(task.priority),
                        ),
                        if (task.isCompleted)
                          const StickerBadge(
                            label: 'Completed',
                            color: AppTheme.completedBadge,
                            icon: Icons.check_circle_rounded,
                            filled: true,
                          )
                        else if (task.isOverdue)
                          StickerBadge(
                            label: task.deadlineAlertText,
                            color: AppTheme.priorityUrgent,
                            icon: Icons.notification_important_rounded,
                            filled: true,
                          )
                        else if (task.isDueSoon)
                          StickerBadge(
                            label: task.deadlineAlertText,
                            color: AppTheme.priorityHigh,
                            icon: Icons.alarm_rounded,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
