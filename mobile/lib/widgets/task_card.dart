import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/task.dart';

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

  Color _priorityBg(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return const Color(0xFFECFDF5);
      case TaskPriority.medium:
        return const Color(0xFFFEF9C3);
      case TaskPriority.high:
        return const Color(0xFFFFF7ED);
      case TaskPriority.urgent:
        return const Color(0xFFFEF2F2);
    }
  }

  Color _priorityFg(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return const Color(0xFF059669);
      case TaskPriority.medium:
        return const Color(0xFFB45309);
      case TaskPriority.high:
        return const Color(0xFFEA580C);
      case TaskPriority.urgent:
        return const Color(0xFFDC2626);
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final priorityColor = _priorityColor(task.priority);
    final accentColor = task.isCompleted ? AppTheme.completedBadge : priorityColor;

    return AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppTheme.softShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: widget.onTap,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 14, 14),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Subtle left color accent strip
                    Container(
                      width: 4,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (widget.onToggleComplete != null) ...[
                                GestureDetector(
                                  onTap: widget.onToggleComplete,
                                  behavior: HitTestBehavior.opaque,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 10),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(7),
                                        color: task.isCompleted
                                            ? AppTheme.completedBadge
                                            : AppTheme.inputFill,
                                      ),
                                      child: task.isCompleted
                                          ? const Icon(
                                              Icons.check_rounded,
                                              size: 14,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                              ],
                              Expanded(
                                child: Text(
                                  task.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: task.isCompleted
                                        ? AppTheme.inkMuted
                                        : AppTheme.navyDark,
                                    decoration: task.isCompleted
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                task.type.label,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.inkSubtle,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${_timeFmt.format(task.startAt)} - ${_timeFmt.format(task.endAt)}',
                            style: AppTheme.tnum(
                              const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.inkMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              if (widget.showAssignee && task.assigneeName != null) ...[
                                CircleAvatar(
                                  radius: 10,
                                  backgroundColor: AppTheme.navyDark,
                                  child: Text(
                                    _initials(task.assigneeName!),
                                    style: const TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    task.assigneeName!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.inkMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              _PastelTag(
                                label: task.priority.label,
                                bgColor: _priorityBg(task.priority),
                                fgColor: _priorityFg(task.priority),
                              ),
                              const SizedBox(width: 6),
                              if (task.isCompleted)
                                const _PastelTag(
                                  label: 'Completed',
                                  bgColor: Color(0xFFECFDF5),
                                  fgColor: Color(0xFF059669),
                                )
                              else if (task.status == TaskStatus.inProgress)
                                const _PastelTag(
                                  label: 'In Progress',
                                  bgColor: Color(0xFFF0F9FF),
                                  fgColor: Color(0xFF0284C7),
                                )
                              else if (!task.isCompleted && task.isOverdue)
                                _PastelTag(
                                  label: task.deadlineAlertText,
                                  bgColor: const Color(0xFFFEF2F2),
                                  fgColor: const Color(0xFFDC2626),
                                )
                              else
                                const _PastelTag(
                                  label: 'Pending',
                                  bgColor: Color(0xFFF1F5F9),
                                  fgColor: Color(0xFF64748B),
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
        ),
      ),
    );
  }
}

class _PastelTag extends StatelessWidget {
  const _PastelTag({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fgColor,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
