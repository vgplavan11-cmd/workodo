import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/notifications/notification_scheduler_service.dart';
import '../core/theme/app_theme.dart';
import '../models/task.dart';
import 'meeting_card.dart';
import 'stickers.dart';
import 'task_card.dart';

Future<void> showNotificationsAlertsSheet(
  BuildContext context, {
  required List<TaskItem> alerts,
  required List<TaskItem> allItems,
  required bool isLead,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppTheme.navyDark.withValues(alpha: 0.45),
    builder: (sheetCtx) => NotificationsAlertsSheet(
      alerts: alerts,
      allItems: allItems,
      isLead: isLead,
    ),
  );
}

class NotificationsAlertsSheet extends StatefulWidget {
  const NotificationsAlertsSheet({
    super.key,
    required this.alerts,
    required this.allItems,
    required this.isLead,
  });

  final List<TaskItem> alerts;
  final List<TaskItem> allItems;
  final bool isLead;

  @override
  State<NotificationsAlertsSheet> createState() =>
      _NotificationsAlertsSheetState();
}

class _NotificationsAlertsSheetState extends State<NotificationsAlertsSheet> {
  late NotificationPreferences _prefs;

  @override
  void initState() {
    super.initState();
    _prefs = NotificationSchedulerService.instance.preferences;
  }

  Future<void> _updatePrefs(NotificationPreferences next) async {
    setState(() => _prefs = next);
    await NotificationSchedulerService.instance.updatePreferences(
      next,
      currentItems: widget.allItems,
    );
  }

  Future<void> _sendTest() async {
    await NotificationSchedulerService.instance.sendTestNotification();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notification sent to your device!'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.85;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_active_rounded,
                    color: AppTheme.navyDark,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Notifications & Alerts',
                      style: AppTheme.tnum(
                        const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navyDark,
                        ),
                      ),
                    ),
                  ),
                  if (widget.alerts.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.yellowSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${widget.alerts.length} active',
                        style: AppTheme.tnum(
                          const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navyDark,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Quick Toggles Card
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppTheme.softShadow,
                      ),
                      child: Column(
                        children: [
                          _ToggleRow(
                            title: 'Task Start Reminders',
                            subtitle: 'Notify at scheduled start time',
                            value: _prefs.taskStartEnabled,
                            onChanged: (v) => _updatePrefs(
                              _prefs.copyWith(taskStartEnabled: v),
                            ),
                          ),
                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          _ToggleRow(
                            title: 'Deadline Warnings',
                            subtitle: 'Pre-deadline & due-now alerts',
                            value: _prefs.deadlineWarningsEnabled,
                            onChanged: (v) => _updatePrefs(
                              _prefs.copyWith(deadlineWarningsEnabled: v),
                            ),
                          ),
                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          _ToggleRow(
                            title: 'Meeting Alerts (15m & Start)',
                            subtitle: 'Heads-up & quick-join notifications',
                            value: _prefs.meetingAlertsEnabled,
                            onChanged: (v) => _updatePrefs(
                              _prefs.copyWith(meetingAlertsEnabled: v),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Send Test Notification CTA
                    FilledButton.icon(
                      onPressed: _sendTest,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.yellowBright,
                        foregroundColor: AppTheme.navyDark,
                        minimumSize: const Size.fromHeight(48),
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Send Test Notification'),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Recent & Upcoming Alerts',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navyDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (widget.alerts.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 22),
                        child: Center(
                          child: Column(
                            children: [
                              EmptyTasksSticker(size: 68),
                              SizedBox(height: 10),
                              Text(
                                'No upcoming deadlines or overdue tasks!',
                                style: TextStyle(
                                  color: AppTheme.inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: widget.alerts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final task = widget.alerts[index];
                          if (task.isMeeting) {
                            return MeetingCard(
                              meeting: task,
                              onTap: () {
                                Navigator.of(context).pop();
                                context.push(
                                  '/tasks/${task.taskId}',
                                  extra: task,
                                );
                              },
                            );
                          }
                          return TaskCard(
                            task: task,
                            showAssignee: widget.isLead && task.isAssigned,
                            onTap: () {
                              Navigator.of(context).pop();
                              context.push(
                                '/tasks/${task.taskId}',
                                extra: task,
                              );
                            },
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navyDark,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: AppTheme.yellowBright,
            activeThumbColor: AppTheme.navyDark,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
