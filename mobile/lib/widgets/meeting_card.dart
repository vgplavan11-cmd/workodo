import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme/app_theme.dart';
import '../models/task.dart';

class MeetingCard extends StatefulWidget {
  const MeetingCard({
    super.key,
    required this.meeting,
    required this.onTap,
  });

  final TaskItem meeting;
  final VoidCallback onTap;

  @override
  State<MeetingCard> createState() => _MeetingCardState();
}

class _MeetingCardState extends State<MeetingCard> {
  static final _timeFmt = DateFormat('h:mm a');
  bool _pressed = false;

  Future<void> _joinMeeting() async {
    final raw = widget.meeting.meetingUrl;
    if (raw == null || raw.isEmpty) return;
    final uri = Uri.tryParse(raw);
    if (uri == null) return;

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open meeting link')),
      );
    }
  }

  Future<void> _copyLink() async {
    final raw = widget.meeting.meetingUrl;
    if (raw == null || raw.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: raw));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Meeting link copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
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
    final meeting = widget.meeting;
    final hasLink = meeting.meetingUrl != null && meeting.meetingUrl!.isNotEmpty;
    final isEnded = meeting.isMeetingEnded;
    final canJoin = hasLink && !isEnded;
    final platform = hasLink ? (meeting.platformName ?? 'Meeting Link') : 'Offline Meeting';
    final names = meeting.attendeeNames.isNotEmpty
        ? meeting.attendeeNames
        : (meeting.audienceType == AudienceType.all ? const ['All'] : const <String>[]);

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
            onLongPress: _copyLink,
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
                    // Forest green vertical accent bar
                    Container(
                      width: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.forestGreen,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.videocam_rounded,
                                  size: 18,
                                  color: AppTheme.forestGreen,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      meeting.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.forestGreen,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE0E7FF),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        platform,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF3730A3),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (canJoin)
                                IconButton(
                                  onPressed: _copyLink,
                                  tooltip: 'Copy meeting link',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 16,
                                    color: AppTheme.inkMuted,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: AppTheme.inkMuted,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${_timeFmt.format(meeting.startAt)} - ${_timeFmt.format(meeting.endAt)}',
                                style: AppTheme.tnum(
                                  const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.inkMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              if (meeting.audienceType == AudienceType.all &&
                                  meeting.attendeeNames.isEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.inputFill,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'All Members',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navyDark,
                                    ),
                                  ),
                                )
                              else
                                _MiniAttendeeStack(
                                  names: names,
                                  initialsBuilder: _initials,
                                ),
                              const Spacer(),
                              if (isEnded)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.completedBadge.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 14,
                                        color: AppTheme.completedBadge,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Ended',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.completedBadge,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else if (canJoin)
                                FilledButton(
                                  onPressed: _joinMeeting,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.forestGreen,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(74, 34),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 6,
                                    ),
                                    shape: const StadiumBorder(),
                                    textStyle: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  child: const Text('Join'),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.yellowSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'In-Person',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.yellowPrimary,
                                    ),
                                  ),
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

class _MiniAttendeeStack extends StatelessWidget {
  const _MiniAttendeeStack({
    required this.names,
    required this.initialsBuilder,
  });

  final List<String> names;
  final String Function(String) initialsBuilder;

  static const _colors = [
    Color(0xFF0F172A),
    Color(0xFFD97706),
    Color(0xFF0284C7),
  ];

  @override
  Widget build(BuildContext context) {
    final visible = names.take(3).toList();
    final extra = names.length - visible.length;
    if (visible.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: (visible.length * 18.0) + 10,
          height: 26,
          child: Stack(
            children: [
              for (int i = 0; i < visible.length; i++)
                Positioned(
                  left: i * 18.0,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _colors[i % _colors.length],
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.8),
                    ),
                    child: Center(
                      child: Text(
                        initialsBuilder(visible[i]),
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (extra > 0) ...[
          const SizedBox(width: 4),
          Text(
            '+$extra',
            style: AppTheme.tnum(
              const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.inkMuted,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
