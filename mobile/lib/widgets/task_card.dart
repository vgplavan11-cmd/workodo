import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/task.dart';
import 'stickers.dart';

class TaskCard extends StatefulWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    this.showAssignee = false,
    this.onToggleComplete,
  });

  final TaskItem task;
  final VoidCallback onTap;
  final bool showAssignee;
  final VoidCallback? onToggleComplete;

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard> {
  static final _timeFmt = DateFormat('h:mm a');
  bool _pressed = false;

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
    final task = widget.task;
    final isAssigned = task.isAssigned;
    final typeColor = isAssigned ? AppTheme.assignedBadge : AppTheme.personalBadge;
    final priorityColor = _priorityColor(task.priority);
    final highlightUrgent = !task.isCompleted && (task.isOverdue || task.priority == TaskPriority.urgent);

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Card(
        color: highlightUrgent ? const Color(0xFFFFF5F5) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: highlightUrgent
                ? AppTheme.priorityUrgent.withValues(alpha: 0.45)
                : AppTheme.yellowBorder,
            width: 1.3,
          ),
        ),
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.onToggleComplete != null) ...[
                  GestureDetector(
                    onTap: widget.onToggleComplete,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2, right: 10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: task.isCompleted
                              ? AppTheme.completedBadge
                              : Colors.transparent,
                          border: Border.all(
                            color: task.isCompleted
                                ? AppTheme.completedBadge
                                : AppTheme.yellowPrimary,
                            width: 2,
                          ),
                        ),
                        child: task.isCompleted
                            ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                            : null,
                      ),
                    ),
                  ),
                ] else ...[
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 5,
                    height: 58,
                    decoration: BoxDecoration(
                      color: task.isCompleted ? AppTheme.completedBadge : priorityColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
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
                          if (widget.showAssignee && task.assigneeName != null) ...[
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
                          else if (task.status == TaskStatus.inProgress)
                            const StickerBadge(
                              label: 'In Progress',
                              color: AppTheme.assignedBadge,
                              icon: Icons.timelapse_rounded,
                            )
                          else
                            StickerBadge(
                              label: 'Pending',
                              color: Colors.grey.shade600,
                              icon: Icons.radio_button_unchecked_rounded,
                            ),
                          if (!task.isCompleted && task.isOverdue)
                            StickerBadge(
                              label: task.deadlineAlertText,
                              color: AppTheme.priorityUrgent,
                              icon: Icons.notification_important_rounded,
                              filled: true,
                            )
                          else if (!task.isCompleted && task.isDueSoon)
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
      ),
    );
  }
}
