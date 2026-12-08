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
    this.shrinkWrap = false,
    this.padding = const EdgeInsets.all(20),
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
  final bool shrinkWrap;
  final EdgeInsetsGeometry padding;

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
  bool _showAdvancedSchedule = false;
  String? _errorMessage;

  static final _dateFmt = DateFormat('EEE, MMM d, yyyy');
  static final _timeFmt = DateFormat('h:mm a');

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _descriptionController = TextEditingController(text: widget.initialDescription);

    final now = DateTime.now();
    final defaultStart =
        widget.initialStartAt ?? DateTime(now.year, now.month, now.day, 9, 0);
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
          _endAt = _startAt.add(
            duration.isNegative ? const Duration(hours: 1) : duration,
          );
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

    if (widget.showAssigneePicker &&
        (_assigneeId == null || _assigneeId!.isEmpty)) {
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
        shrinkWrap: widget.shrinkWrap,
        physics: widget.shrinkWrap
            ? const NeverScrollableScrollPhysics()
            : null,
        padding: widget.padding,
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
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          // Main Task Title Input
          TextFormField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.navyDark,
            ),
            decoration: InputDecoration(
              hintText: 'What needs to get done?',
              hintStyle: const TextStyle(
                color: AppTheme.inkSubtle,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              filled: true,
              fillColor: AppTheme.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: AppTheme.navyDark.withValues(alpha: 0.14),
                  width: 1.2,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: AppTheme.navyDark.withValues(alpha: 0.14),
                  width: 1.2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppTheme.navyDark,
                  width: 1.6,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Title is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          // Expandable light gray-tinted description box
          TextFormField(
            controller: _descriptionController,
            minLines: 2,
            maxLines: 4,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: AppTheme.navyDark,
            ),
            decoration: InputDecoration(
              hintText: 'Description',
              hintStyle: const TextStyle(
                color: AppTheme.inkSubtle,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
              ),
              filled: true,
              fillColor: AppTheme.inputFillAlt,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: AppTheme.navyDark.withValues(alpha: 0.25),
                  width: 1.2,
                ),
              ),
            ),
          ),
          if (widget.showAssigneePicker) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue:
                  members.any((m) => m.userId == _assigneeId) ? _assigneeId : null,
              decoration: InputDecoration(
                labelText: 'Assign To',
                filled: true,
                fillColor: AppTheme.inputFillAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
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
              validator: (val) =>
                  val == null || val.isEmpty ? 'Please select a member' : null,
            ),
          ],
          const SizedBox(height: 18),
          const Text(
            'Priority',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.navyDark,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: TaskPriority.values.map((p) {
              final selected = _priority == p;
              final isLast = p == TaskPriority.values.last;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: isLast ? 0 : 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _priority = p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.yellowSoft
                            : AppTheme.inputFillAlt,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: selected
                              ? AppTheme.yellowPrimary
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          p.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                            color: selected
                                ? AppTheme.navyDark
                                : AppTheme.inkMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          // Dual side-by-side date/time picker pills
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _PickerPill(
                  label: _dateFmt.format(_startAt),
                  onTap: () => _pickDate(isStart: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _PickerPill(
                  label: _timeFmt.format(_startAt),
                  onTap: () => _pickTime(isStart: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Subtle toggle for End time & Deadline alert
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () =>
                  setState(() => _showAdvancedSchedule = !_showAdvancedSchedule),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.inkMuted,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(
                _showAdvancedSchedule
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.tune_rounded,
                size: 16,
              ),
              label: Text(
                _showAdvancedSchedule
                    ? 'Hide end time & alert'
                    : 'Ends ${_timeFmt.format(_endAt)} · Alert settings',
                style: AppTheme.tnum(
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: _PickerPill(
                          label: _dateFmt.format(_endAt),
                          onTap: () => _pickDate(isStart: false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: _PickerPill(
                          label: _timeFmt.format(_endAt),
                          onTap: () => _pickTime(isStart: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    initialValue: _alertBeforeMinutes,
                    decoration: InputDecoration(
                      labelText: 'Deadline Alert',
                      filled: true,
                      fillColor: AppTheme.inputFillAlt,
                      prefixIcon: const Icon(
                        Icons.notifications_active_outlined,
                        size: 19,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Default (24 hours before)'),
                      ),
                      DropdownMenuItem<int?>(
                        value: 15,
                        child: Text('15 minutes before deadline'),
                      ),
                      DropdownMenuItem<int?>(
                        value: 60,
                        child: Text('1 hour before deadline'),
                      ),
                      DropdownMenuItem<int?>(
                        value: 180,
                        child: Text('3 hours before deadline'),
                      ),
                      DropdownMenuItem<int?>(
                        value: 1440,
                        child: Text('1 day before deadline'),
                      ),
                    ],
                    onChanged: (val) =>
                        setState(() => _alertBeforeMinutes = val),
                  ),
                ],
              ),
            ),
            crossFadeState: _showAdvancedSchedule
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
          const SizedBox(height: 20),
          // Vibrant solid warm yellow CTA button
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.yellowPrimary.withValues(alpha: 0.30),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: FilledButton(
              onPressed: _isSubmitting ? null : _handleSubmit,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.yellowBright,
                foregroundColor: AppTheme.navyDark,
                minimumSize: const Size.fromHeight(54),
                shape: const StadiumBorder(),
                elevation: 0,
                textStyle: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.navyDark,
                      ),
                    )
                  : Text(widget.submitLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerPill extends StatelessWidget {
  const _PickerPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.inputFillAlt,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Center(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.tnum(
                const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.navyDark,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
