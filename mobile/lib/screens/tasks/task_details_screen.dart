import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../models/task.dart';
import '../../providers/auth_provider.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/stickers.dart';

class TaskDetailsScreen extends ConsumerStatefulWidget {
  const TaskDetailsScreen({
    super.key,
    required this.taskId,
    this.initialTask,
  });

  final String taskId;
  final TaskItem? initialTask;

  @override
  ConsumerState<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends ConsumerState<TaskDetailsScreen> {
  TaskItem? _task;
  bool _loading = false;
  bool _deleting = false;
  bool _updatingStatus = false;
  String? _error;

  static final _dateFmt = DateFormat('EEE, MMM d, yyyy');
  static final _timeFmt = DateFormat('h:mm a');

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

  Future<void> _updateStatus(TaskItem task, TaskStatus newStatus) async {
    if (_updatingStatus || task.status == newStatus) return;
    setState(() => _updatingStatus = true);
    try {
      final updated = await ref.read(taskRepositoryProvider).updateTask(
            task.taskId,
            status: newStatus,
          );
      await ref.read(calendarProvider.notifier).refresh();
      ref.invalidate(teamAssignedTasksProvider);
      if (mounted) {
        setState(() {
          _task = updated;
          _updatingStatus = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status updated to ${newStatus.label}')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _updatingStatus = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _confirmDelete(TaskItem task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Are you sure you want to delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              minimumSize: const Size(88, 40),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ref.read(taskRepositoryProvider).deleteTask(task.taskId);
      await ref.read(calendarProvider.notifier).refresh();
      ref.invalidate(teamAssignedTasksProvider);
      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _deleting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final user = auth.user;
    final theme = Theme.of(context);
    final task = _task;

    final canEditPersonal =
        task != null && user != null && task.isPersonal && task.ownerId == user.userId;
    final canEditAssigned = task != null &&
        user != null &&
        task.isAssigned &&
        user.isTeamLead &&
        task.creatorId == user.userId;
    final canDeleteMeeting = task != null &&
        user != null &&
        task.isMeeting &&
        user.isTeamLead &&
        task.creatorId == user.userId;
    final canModify = canEditPersonal || canEditAssigned;
    final canDelete = canModify || canDeleteMeeting;
    final canUpdateStatus = task != null &&
        user != null &&
        ((task.isPersonal && task.ownerId == user.userId) ||
            (task.isAssigned && task.assigneeId == user.userId));

    return Scaffold(
      appBar: AppBar(
        title: Text(task?.isMeeting == true ? 'Meeting Details' : 'Task Details'),
        actions: [
          if (canModify && !_deleting)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Task',
              onPressed: () async {
                final route = task.isPersonal
                    ? '/tasks/${task.taskId}/edit-personal'
                    : '/tasks/${task.taskId}/edit-assigned';
                final updated = await context.push<TaskItem>(route, extra: task);
                if (updated != null && mounted) {
                  setState(() => _task = updated);
                }
              },
            ),
          if (canDelete && !_deleting)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: task.isMeeting ? 'Cancel Meeting' : 'Delete Task',
              onPressed: () => _confirmDelete(task),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _loadTask,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : task == null
                  ? const Center(child: Text('Task not found'))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _TypeChip(task: task),
                                    StickerBadge(
                                      label: task.priority.label,
                                      color: switch (task.priority) {
                                        TaskPriority.low => AppTheme.priorityLow,
                                        TaskPriority.medium => AppTheme.priorityMedium,
                                        TaskPriority.high => AppTheme.priorityHigh,
                                        TaskPriority.urgent => AppTheme.priorityUrgent,
                                      },
                                      icon: Icons.flag_rounded,
                                    ),
                                    StickerBadge(
                                      label: task.isMeetingEnded
                                          ? 'Ended'
                                          : task.status.label,
                                      color: (task.isCompleted || task.isMeetingEnded)
                                          ? AppTheme.completedBadge
                                          : AppTheme.inkDark,
                                      filled: task.isCompleted || task.isMeetingEnded,
                                    ),
                                    if (!task.isCompleted && (task.isOverdue || task.isDueSoon))
                                      StickerBadge(
                                        label: task.deadlineAlertText,
                                        color: task.isOverdue
                                            ? AppTheme.priorityUrgent
                                            : AppTheme.priorityHigh,
                                        icon: Icons.alarm_rounded,
                                        filled: task.isOverdue,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  task.title,
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _DetailRow(
                                  icon: Icons.play_circle_outline,
                                  label: 'Starts',
                                  value:
                                      '${_dateFmt.format(task.startAt)} • ${_timeFmt.format(task.startAt)}',
                                ),
                                const SizedBox(height: 10),
                                _DetailRow(
                                  icon: Icons.stop_circle_outlined,
                                  label: 'Ends',
                                  value:
                                      '${_dateFmt.format(task.endAt)} • ${_timeFmt.format(task.endAt)}',
                                ),
                                if (task.isMeeting) ...[
                                  const SizedBox(height: 10),
                                  _DetailRow(
                                    icon: Icons.videocam_outlined,
                                    label: 'Platform',
                                    value: task.platformName ?? 'Meeting Link',
                                  ),
                                  const SizedBox(height: 10),
                                  _DetailRow(
                                    icon: Icons.group_outlined,
                                    label: 'Attendees',
                                    value: task.attendeeNames.isNotEmpty
                                        ? task.attendeeNames.join(', ')
                                        : 'All Members',
                                  ),
                                  if (!task.isMeetingEnded &&
                                      task.meetingUrl != null &&
                                      task.meetingUrl!.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    FilledButton.icon(
                                      onPressed: () async {
                                        final uri = Uri.tryParse(task.meetingUrl!);
                                        if (uri != null) {
                                          await launchUrl(
                                            uri,
                                            mode: LaunchMode.externalApplication,
                                          );
                                        }
                                      },
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppTheme.forestGreen,
                                        foregroundColor: Colors.white,
                                        shape: const StadiumBorder(),
                                      ),
                                      icon: const Icon(Icons.videocam_rounded),
                                      label: const Text('Join Meeting'),
                                    ),
                                  ],
                                ],
                                if (task.isAssigned) ...[
                                  const SizedBox(height: 10),
                                  _DetailRow(
                                    icon: Icons.person_outline,
                                    label: 'Assignee',
                                    value: task.assigneeName ?? task.assigneeId ?? 'Member',
                                  ),
                                  if (task.creatorName != null) ...[
                                    const SizedBox(height: 10),
                                    _DetailRow(
                                      icon: Icons.badge_outlined,
                                      label: 'Assigned By',
                                      value: task.creatorName!,
                                    ),
                                  ],
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (canUpdateStatus) ...[
                          const SizedBox(height: 14),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Update Status',
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                      if (_updatingStatus) ...[
                                        const SizedBox(width: 10),
                                        const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: TaskStatus.values.map((s) {
                                      final selected = task.status == s;
                                      final color = switch (s) {
                                        TaskStatus.pending => Colors.grey.shade700,
                                        TaskStatus.inProgress => AppTheme.assignedBadge,
                                        TaskStatus.completed => AppTheme.completedBadge,
                                      };
                                      return ChoiceChip(
                                        label: Text(s.label),
                                        selected: selected,
                                        selectedColor: color.withValues(alpha: 0.20),
                                        side: BorderSide(
                                          color: selected ? color : AppTheme.yellowBorder,
                                        ),
                                        labelStyle: TextStyle(
                                          color: selected ? color : AppTheme.inkDark,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        onSelected: _updatingStatus
                                            ? null
                                            : (_) => _updateStatus(task, s),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ] else if (canEditAssigned) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.yellowSoft,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppTheme.yellowBorder),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.visibility_outlined,
                                  color: AppTheme.inkDark,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Assigned to ${task.assigneeName ?? 'Member'} • Status: ${task.isCompleted ? 'Done' : task.status.label}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.inkDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Description',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  task.description.isEmpty
                                      ? 'No description provided.'
                                      : task.description,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: task.description.isEmpty ? Colors.grey.shade600 : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (task.isAssigned && !canModify) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.indigo.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.info_outline, color: theme.colorScheme.primary, size: 20),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Text(
                                    'You can update task status above. Other task details can only be edited by your Team Lead.',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_deleting) ...[
                          const SizedBox(height: 20),
                          const Center(child: CircularProgressIndicator()),
                        ],
                      ],
                    ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.task});

  final TaskItem task;

  @override
  Widget build(BuildContext context) {
    final color = task.isMeeting
        ? AppTheme.forestGreen
        : (task.isAssigned ? AppTheme.assignedBadge : AppTheme.personalBadge);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        task.type.label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 10),
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
