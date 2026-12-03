import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/task.dart';
import '../models/user.dart';

class TaskFormData {
  const TaskFormData({
    required this.title,
    required this.description,
    required this.startAt,
    required this.endAt,
    this.priority = TaskPriority.medium,
    this.alertBeforeMinutes,
    this.assigneeId,
  });

  final String title;
  final String description;
  final DateTime startAt;
  final DateTime endAt;
  final TaskPriority priority;
  final int? alertBeforeMinutes;
  final String? assigneeId;
}

class TaskForm extends StatefulWidget {
  const TaskForm({
    super.key,
    required this.submitLabel,
    required this.onSubmit,
    this.initialTitle = '',
    this.initialDescription = '',
    this.initialStartAt,
    this.initialEndAt,
    this.initialPriority = TaskPriority.medium,
    this.initialAlertBeforeMinutes,
    this.initialAssigneeId,
    this.members,
    this.showAssigneePicker = false,
  });

  final String submitLabel;
  final Future<void> Function(TaskFormData data) onSubmit;
  final String initialTitle;
  final String initialDescription;
  final DateTime? initialStartAt;
  final DateTime? initialEndAt;
  final TaskPriority initialPriority;
  final int? initialAlertBeforeMinutes;
  final String? initialAssigneeId;
  final List<AppUser>? members;
  final bool showAssigneePicker;

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late DateTime _startAt;
  late DateTime _endAt;
  late TaskPriority _priority;
  int? _alertBeforeMinutes;
  String? _assigneeId;
  bool _isSubmitting = false;
  String? _errorMessage;

  static final _dateFmt = DateFormat('EEE, MMM d, yyyy');
  static final _timeFmt = DateFormat('h:mm a');

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _descriptionController = TextEditingController(text: widget.initialDescription);

    final now = DateTime.now();
    final defaultStart = widget.initialStartAt ??
        DateTime(now.year, now.month, now.day, 9, 0);
    _startAt = defaultStart;
    _endAt = widget.initialEndAt ?? defaultStart.add(const Duration(hours: 1));
    _priority = widget.initialPriority;
    _alertBeforeMinutes = widget.initialAlertBeforeMinutes;
    _assigneeId = widget.initialAssigneeId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final current = isStart ? _startAt : _endAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;

    setState(() {
      final updated = DateTime(
        picked.year,
        picked.month,
        picked.day,
        current.hour,
        current.minute,
      );
      if (isStart) {
        final duration = _endAt.difference(_startAt);
        _startAt = updated;
        if (_endAt.isBefore(_startAt)) {
          _endAt = _startAt.add(duration.isNegative ? const Duration(hours: 1) : duration);
        }
      } else {
        _endAt = updated;
      }
      _errorMessage = null;
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startAt : _endAt;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null) return;

    setState(() {
      final updated = DateTime(
        current.year,
        current.month,
        current.day,
        picked.hour,
        picked.minute,
      );
      if (isStart) {
        _startAt = updated;
        if (_endAt.isBefore(_startAt)) {
          _endAt = _startAt.add(const Duration(hours: 1));
        }
      } else {
        _endAt = updated;
      }
      _errorMessage = null;
    });
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_endAt.isBefore(_startAt)) {
      setState(() {
        _errorMessage = 'End date and time must be after start date and time.';
      });
      return;
    }

    if (widget.showAssigneePicker && (_assigneeId == null || _assigneeId!.isEmpty)) {
      setState(() {
        _errorMessage = 'Please select a team member.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await widget.onSubmit(
        TaskFormData(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          startAt: _startAt,
          endAt: _endAt,
          priority: _priority,
          alertBeforeMinutes: _alertBeforeMinutes,
          assigneeId: _assigneeId,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = widget.members ?? const [];

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
              ),
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Title',
              hintText: 'Enter task title',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Title is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'Optional task details',
              alignLabelWithHint: true,
            ),
          ),
          if (widget.showAssigneePicker) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: members.any((m) => m.userId == _assigneeId) ? _assigneeId : null,
              decoration: const InputDecoration(
                labelText: 'Assign To',
              ),
              items: members
                  .map(
                    (m) => DropdownMenuItem(
                      value: m.userId,
                      child: Text('${m.name} (${m.email})'),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() {
                  _assigneeId = val;
                  _errorMessage = null;
                });
              },
              validator: (val) => val == null || val.isEmpty ? 'Please select a member' : null,
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Priority',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: TaskPriority.values.map((p) {
              final selected = _priority == p;
              final color = switch (p) {
                TaskPriority.low => AppTheme.priorityLow,
                TaskPriority.medium => AppTheme.priorityMedium,
                TaskPriority.high => AppTheme.priorityHigh,
                TaskPriority.urgent => AppTheme.priorityUrgent,
              };
              return ChoiceChip(
                label: Text(p.label),
                selected: selected,
                selectedColor: color.withValues(alpha: 0.22),
                side: BorderSide(color: selected ? color : AppTheme.yellowBorder),
                labelStyle: TextStyle(
                  color: selected ? color : AppTheme.inkDark,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _priority = p),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<int?>(
            initialValue: _alertBeforeMinutes,
            decoration: const InputDecoration(
              labelText: 'Deadline Alert',
              prefixIcon: Icon(Icons.notifications_active_outlined),
            ),
            items: const [
              DropdownMenuItem<int?>(value: null, child: Text('Default (24 hours before)')),
              DropdownMenuItem<int?>(value: 15, child: Text('15 minutes before deadline')),
              DropdownMenuItem<int?>(value: 60, child: Text('1 hour before deadline')),
              DropdownMenuItem<int?>(value: 180, child: Text('3 hours before deadline')),
              DropdownMenuItem<int?>(value: 1440, child: Text('1 day before deadline')),
            ],
            onChanged: (val) => setState(() => _alertBeforeMinutes = val),
          ),
          const SizedBox(height: 20),
          Text(
            'Start',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _PickerTile(
                  icon: Icons.calendar_today_outlined,
                  label: _dateFmt.format(_startAt),
                  onTap: () => _pickDate(isStart: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _PickerTile(
                  icon: Icons.access_time,
                  label: _timeFmt.format(_startAt),
                  onTap: () => _pickTime(isStart: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'End',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _PickerTile(
                  icon: Icons.calendar_today_outlined,
                  label: _dateFmt.format(_endAt),
                  onTap: () => _pickDate(isStart: false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _PickerTile(
                  icon: Icons.access_time,
                  label: _timeFmt.format(_endAt),
                  onTap: () => _pickTime(isStart: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _isSubmitting ? null : _handleSubmit,
            child: _isSubmitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: const InputDecoration(
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
