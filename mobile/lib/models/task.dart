enum TaskType {
  personal('PERSONAL'),
  assigned('ASSIGNED'),
  meeting('MEETING');

  const TaskType(this.apiValue);
  final String apiValue;

  static TaskType fromApi(String value) {
    switch (value) {
      case 'ASSIGNED':
        return TaskType.assigned;
      case 'MEETING':
        return TaskType.meeting;
      default:
        return TaskType.personal;
    }
  }

  String get label {
    switch (this) {
      case TaskType.assigned:
        return 'Assigned';
      case TaskType.meeting:
        return 'Meeting';
      case TaskType.personal:
        return 'Personal';
    }
  }
}

enum AudienceType {
  all('ALL', 'All Members'),
  selected('SELECTED', 'Select Members');

  const AudienceType(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static AudienceType fromApi(String? value) {
    return value == 'SELECTED' ? AudienceType.selected : AudienceType.all;
  }
}

enum TaskStatus {
  pending('PENDING', 'Pending'),
  inProgress('IN_PROGRESS', 'In Progress'),
  completed('COMPLETED', 'Completed');

  const TaskStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static TaskStatus fromApi(String value) {
    switch (value) {
      case 'IN_PROGRESS':
        return TaskStatus.inProgress;
      case 'COMPLETED':
        return TaskStatus.completed;
      default:
        return TaskStatus.pending;
    }
  }
}

enum TaskPriority {
  low('LOW', 'Low'),
  medium('MEDIUM', 'Medium'),
  high('HIGH', 'High'),
  urgent('URGENT', 'Urgent');

  const TaskPriority(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static TaskPriority fromApi(String value) {
    switch (value) {
      case 'LOW':
        return TaskPriority.low;
      case 'HIGH':
        return TaskPriority.high;
      case 'URGENT':
        return TaskPriority.urgent;
      default:
        return TaskPriority.medium;
    }
  }
}

class TaskItem {
  const TaskItem({
    required this.taskId,
    required this.title,
    required this.description,
    required this.startAt,
    required this.endAt,
    required this.type,
    required this.status,
    this.priority = TaskPriority.medium,
    this.alertBeforeMinutes,
    required this.ownerId,
    required this.creatorId,
    this.assigneeId,
    this.assigneeName,
    this.creatorName,
    this.meetingUrl,
    this.platformName,
    this.audienceType,
    this.attendeeIds = const [],
    this.attendeeNames = const [],
  });

  final String taskId;
  final String title;
  final String description;
  final DateTime startAt;
  final DateTime endAt;
  final TaskType type;
  final TaskStatus status;
  final TaskPriority priority;
  final int? alertBeforeMinutes;
  final String ownerId;
  final String creatorId;
  final String? assigneeId;
  final String? assigneeName;
  final String? creatorName;
  final String? meetingUrl;
  final String? platformName;
  final AudienceType? audienceType;
  final List<String> attendeeIds;
  final List<String> attendeeNames;

  bool get isPersonal => type == TaskType.personal;
  bool get isAssigned => type == TaskType.assigned;
  bool get isMeeting => type == TaskType.meeting;
  bool get isCompleted => status == TaskStatus.completed;
  bool get isMeetingEnded => isMeeting && (isCompleted || endAt.isBefore(DateTime.now()));

  bool get isOverdue => !isCompleted && !isMeetingEnded && endAt.isBefore(DateTime.now());

  bool get isDueSoon {
    if (isCompleted || isOverdue) return false;
    final thresholdMinutes = alertBeforeMinutes ?? (24 * 60);
    final diff = endAt.difference(DateTime.now());
    return diff.inMinutes <= thresholdMinutes;
  }

  String get deadlineAlertText {
    if (isCompleted) return 'Done';
    final now = DateTime.now();
    final diff = endAt.difference(now);
    if (diff.isNegative) {
      final overdue = now.difference(endAt);
      if (overdue.inDays >= 1) return 'Overdue ${overdue.inDays}d';
      if (overdue.inHours >= 1) return 'Overdue ${overdue.inHours}h';
      return 'Overdue ${overdue.inMinutes.clamp(1, 59)}m';
    }
    if (diff.inMinutes < 60) {
      return isMeeting
          ? 'Starts in ${diff.inMinutes.clamp(1, 59)}m'
          : 'Ends in ${diff.inMinutes.clamp(1, 59)}m';
    }
    if (diff.inHours < 24) {
      return isMeeting ? 'Starts in ${diff.inHours}h' : 'Ends in ${diff.inHours}h';
    }
    if (diff.inDays == 1) return isMeeting ? 'Tomorrow' : 'Due tomorrow';
    return isMeeting ? 'In ${diff.inDays}d' : 'Due in ${diff.inDays}d';
  }

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    final rawAttendeeIds = json['attendeeIds'];
    final rawAttendeeNames = json['attendeeNames'];
    return TaskItem(
      taskId: json['taskId'] as String,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      startAt: DateTime.parse(json['startAt'] as String).toLocal(),
      endAt: DateTime.parse(json['endAt'] as String).toLocal(),
      type: TaskType.fromApi(json['type'] as String),
      status: TaskStatus.fromApi((json['status'] as String?) ?? 'PENDING'),
      priority: TaskPriority.fromApi((json['priority'] as String?) ?? 'MEDIUM'),
      alertBeforeMinutes: (json['alertBeforeMinutes'] as num?)?.toInt(),
      ownerId: json['ownerId'] as String,
      creatorId: json['creatorId'] as String,
      assigneeId: json['assigneeId'] as String?,
      assigneeName: json['assigneeName'] as String?,
      creatorName: json['creatorName'] as String?,
      meetingUrl: json['meetingUrl'] as String?,
      platformName: json['platformName'] as String?,
      audienceType: json['audienceType'] != null
          ? AudienceType.fromApi(json['audienceType'] as String?)
          : null,
      attendeeIds: rawAttendeeIds is List
          ? rawAttendeeIds.whereType<String>().toList()
          : const [],
      attendeeNames: rawAttendeeNames is List
          ? rawAttendeeNames.whereType<String>().toList()
          : const [],
    );
  }
}
