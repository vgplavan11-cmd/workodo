import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/meeting_utils.dart';
import '../models/task.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../providers/calendar_provider.dart';
import '../providers/team_provider.dart';
import 'task_form.dart';

/// Opens the "New Personal Task / Schedule Team Meeting" modal bottom sheet.
Future<void> showNewPersonalTaskSheet(
  BuildContext context, {
  DateTime? initialDate,
  bool meetingOnly = false,
  bool personalOnly = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppTheme.navyDark.withValues(alpha: 0.45),
    builder: (sheetContext) => NewPersonalTaskSheet(
      initialDate: initialDate,
      meetingOnly: meetingOnly,
      personalOnly: personalOnly,
    ),
  );
}

class NewPersonalTaskSheet extends ConsumerStatefulWidget {
  const NewPersonalTaskSheet({
    super.key,
    this.initialDate,
    this.meetingOnly = false,
    this.personalOnly = false,
  });

  final DateTime? initialDate;
  final bool meetingOnly;
  final bool personalOnly;

  @override
  ConsumerState<NewPersonalTaskSheet> createState() => _NewPersonalTaskSheetState();
}

class _NewPersonalTaskSheetState extends ConsumerState<NewPersonalTaskSheet> {
  late bool _isMeetingMode;

  @override
  void initState() {
    super.initState();
    _isMeetingMode = widget.meetingOnly;
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final isLead = auth.isTeamLead;
    final baseDate = widget.initialDate ?? ref.read(calendarProvider).selectedDay;
    final startAt = DateTime(baseDate.year, baseDate.month, baseDate.day, 9, 0);
    final endAt = startAt.add(const Duration(hours: 1));
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.90;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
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
              const SizedBox(height: 16),
              Text(
                _isMeetingMode && isLead
                    ? 'Schedule Team Meeting'
                    : 'New Personal Task',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: AppTheme.navyDark,
                ),
              ),
              if (isLead && !widget.meetingOnly && !widget.personalOnly) ...[
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _ModePillSwitcher(
                    isMeetingMode: _isMeetingMode,
                    onChanged: (val) => setState(() => _isMeetingMode = val),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _isMeetingMode && isLead
                    ? _TeamMeetingForm(
                        key: const ValueKey('meeting_form'),
                        initialDate: baseDate,
                      )
                    : TaskForm(
                        key: const ValueKey('personal_task_form'),
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                            Navigator.of(context).pop();
                          }
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModePillSwitcher extends StatelessWidget {
  const _ModePillSwitcher({
    required this.isMeetingMode,
    required this.onChanged,
  });

  final bool isMeetingMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.inputFill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SwitcherOption(
              label: 'Personal Task',
              selected: !isMeetingMode,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _SwitcherOption(
              label: 'Team Meeting',
              selected: isMeetingMode,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitcherOption extends StatelessWidget {
  const _SwitcherOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.bentoDark : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppTheme.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamMeetingForm extends ConsumerStatefulWidget {
  const _TeamMeetingForm({super.key, required this.initialDate});

  final DateTime initialDate;

  @override
  ConsumerState<_TeamMeetingForm> createState() => _TeamMeetingFormState();
}

class _TeamMeetingFormState extends ConsumerState<_TeamMeetingForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _urlController = TextEditingController();
  final _notesController = TextEditingController();

  late DateTime _startAt;
  late DateTime _endAt;
  AudienceType _audienceType = AudienceType.all;
  final Set<String> _selectedMemberIds = {};
  bool _isOnline = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  ParsedMeetingUrl? _detectedUrl;

  static final _dateFmt = DateFormat('EEE, MMM d, yyyy');
  static final _timeFmt = DateFormat('h:mm a');

  @override
  void initState() {
    super.initState();
    final d = widget.initialDate;
    _startAt = DateTime(d.year, d.month, d.day, 10, 0);
    _endAt = _startAt.add(const Duration(minutes: 30));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onUrlChanged(String value) {
    setState(() {
      _detectedUrl = parseMeetingUrl(value);
      _errorMessage = null;
    });
  }

  Future<void> _pasteUrl() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final text = clip?.text?.trim();
    if (text != null && text.isNotEmpty) {
      _urlController.text = text;
      _onUrlChanged(text);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      _startAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _startAt.hour,
        _startAt.minute,
      );
      _endAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _endAt.hour,
        _endAt.minute,
      );
      if (!_endAt.isAfter(_startAt)) {
        _endAt = _startAt.add(const Duration(minutes: 30));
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
        final duration = _endAt.difference(_startAt);
        _startAt = updated;
        _endAt = _startAt.add(
          duration.inMinutes > 0 ? duration : const Duration(minutes: 30),
        );
      } else {
        _endAt = updated;
      }
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    ParsedMeetingUrl? parsed;
    if (_isOnline) {
      parsed = parseMeetingUrl(_urlController.text);
      if (parsed == null) {
        setState(() => _errorMessage = 'Please enter a valid meeting link URL.');
        return;
      }
    }
    if (!_endAt.isAfter(_startAt)) {
      setState(() => _errorMessage = 'End time must be after start time.');
      return;
    }
    if (_audienceType == AudienceType.selected && _selectedMemberIds.isEmpty) {
      setState(
        () => _errorMessage = 'Please select at least one team member.',
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    await HapticFeedback.lightImpact();

    try {
      await ref.read(taskRepositoryProvider).createMeeting(
            title: _titleController.text.trim(),
            meetingUrl: _isOnline ? parsed?.normalizedUrl : null,
            startAt: _startAt,
            endAt: _endAt,
            audienceType: _audienceType,
            attendeeIds: _selectedMemberIds.toList(),
            description: _notesController.text.trim(),
          );
      await ref.read(calendarProvider.notifier).refresh();
      ref.invalidate(teamAssignedTasksProvider);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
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
    final membersAsync = ref.watch(teamMembersProvider);
    final members = membersAsync.valueOrNull ?? const <AppUser>[];
    final canSubmit = !_isSubmitting &&
        (_audienceType == AudienceType.all || _selectedMemberIds.isNotEmpty);

    return Form(
      key: _formKey,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 12),
            ],
            const Text(
              'Meeting Title',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.navyDark,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.navyDark,
              ),
              decoration: InputDecoration(
                hintText: 'e.g., Weekly Sprint Sync',
                hintStyle: const TextStyle(
                  color: AppTheme.inkSubtle,
                  fontWeight: FontWeight.w500,
                ),
                filled: true,
                fillColor: AppTheme.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AppTheme.navyDark.withValues(alpha: 0.16),
                    width: 1.2,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AppTheme.navyDark.withValues(alpha: 0.16),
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
              validator: (val) =>
                  val == null || val.trim().isEmpty ? 'Meeting title is required' : null,
            ),
            const SizedBox(height: 14),
            const Text(
              'Meeting Mode',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.navyDark,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _AudiencePill(
                    label: 'Online',
                    selected: _isOnline,
                    onTap: () => setState(() {
                      _isOnline = true;
                      _errorMessage = null;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AudiencePill(
                    label: 'Offline',
                    selected: !_isOnline,
                    onTap: () => setState(() {
                      _isOnline = false;
                      _errorMessage = null;
                    }),
                  ),
                ),
              ],
            ),
            if (_isOnline) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text(
                    'Meeting Link (Universal URL)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navyDark,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.link_rounded, size: 15, color: AppTheme.inkMuted),
                  const Spacer(),
                  if (_detectedUrl != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E7FF),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _detectedUrl!.platformName,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF3730A3),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                onChanged: _onUrlChanged,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.navyDark,
                ),
                decoration: InputDecoration(
                  hintText: 'https://meet.google.com/... or zoom.us/...',
                  hintStyle: const TextStyle(
                    color: AppTheme.inkSubtle,
                    fontSize: 13.5,
                  ),
                  filled: true,
                  fillColor: AppTheme.inputFill,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  suffixIcon: TextButton(
                    onPressed: _pasteUrl,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.navyDark,
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Paste'),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (val) {
                  if (!_isOnline) return null;
                  if (val == null || parseMeetingUrl(val) == null) {
                    return 'Enter a valid meeting URL';
                  }
                  return null;
                },
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Audience',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.navyDark,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _AudiencePill(
                    label: 'All Members',
                    selected: _audienceType == AudienceType.all,
                    onTap: () => setState(() {
                      _audienceType = AudienceType.all;
                      _errorMessage = null;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AudiencePill(
                    label: 'Select Members',
                    selected: _audienceType == AudienceType.selected,
                    onTap: () => setState(() {
                      _audienceType = AudienceType.selected;
                      _errorMessage = null;
                    }),
                  ),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: _audienceType == AudienceType.selected
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: membersAsync.when(
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        error: (_, __) => const Text(
                          'Could not load team members',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.priorityUrgent,
                          ),
                        ),
                        data: (_) {
                          if (members.isEmpty) {
                            return const Text(
                              'No team members found yet.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.inkMuted,
                              ),
                            );
                          }
                          return SizedBox(
                            height: 76,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: members.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                final m = members[index];
                                final isSelected =
                                    _selectedMemberIds.contains(m.userId);
                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      if (isSelected) {
                                        _selectedMemberIds.remove(m.userId);
                                      } else {
                                        _selectedMemberIds.add(m.userId);
                                      }
                                      _errorMessage = null;
                                    });
                                  },
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          Container(
                                            width: 46,
                                            height: 46,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: isSelected
                                                  ? AppTheme.bentoDark
                                                  : AppTheme.inputFill,
                                              border: Border.all(
                                                color: isSelected
                                                    ? AppTheme.yellowBright
                                                    : Colors.transparent,
                                                width: 2.2,
                                              ),
                                            ),
                                            child: Center(
                                              child: Text(
                                                _initials(m.name),
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                  color: isSelected
                                                      ? Colors.white
                                                      : AppTheme.navyDark,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (isSelected)
                                            Positioned(
                                              top: -2,
                                              right: -2,
                                              child: Container(
                                                width: 18,
                                                height: 18,
                                                decoration: const BoxDecoration(
                                                  color: AppTheme.bentoDark,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.check_rounded,
                                                  size: 12,
                                                  color: AppTheme.yellowBright,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      SizedBox(
                                        width: 58,
                                        child: Text(
                                          m.name.split(' ').first,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? AppTheme.navyDark
                                                : AppTheme.inkMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 14),
            const Text(
              'Date & Time',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.navyDark,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _CompactPillButton(
                    label: _dateFmt.format(_startAt),
                    onTap: _pickDate,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: _CompactPillButton(
                    label: _timeFmt.format(_startAt),
                    onTap: () => _pickTime(isStart: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: _CompactPillButton(
                    label: _timeFmt.format(_endAt),
                    onTap: () => _pickTime(isStart: false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              minLines: 2,
              maxLines: 3,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppTheme.navyDark,
              ),
              decoration: InputDecoration(
                hintText: 'Agenda / Notes (Optional)',
                hintStyle: const TextStyle(
                  color: AppTheme.inkSubtle,
                  fontSize: 13.5,
                ),
                filled: true,
                fillColor: AppTheme.inputFillAlt,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: canSubmit
                    ? [
                        BoxShadow(
                          color: AppTheme.yellowPrimary.withValues(alpha: 0.30),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              child: FilledButton(
                onPressed: canSubmit ? _submit : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.yellowBright,
                  disabledBackgroundColor: AppTheme.inputFill,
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
                    : const Text('Schedule Meeting'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AudiencePill extends StatelessWidget {
  const _AudiencePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.bentoDark : AppTheme.inputFill,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppTheme.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactPillButton extends StatelessWidget {
  const _CompactPillButton({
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.tnum(
                const TextStyle(
                  fontSize: 12.5,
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
