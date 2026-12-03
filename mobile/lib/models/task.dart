enum TaskType {
  personal('PERSONAL'),
  assigned('ASSIGNED');

  const TaskType(this.apiValue);
  final String apiValue;

  static TaskType fromApi(String value) {
    return value == 'ASSIGNED' ? TaskType.assigned : TaskType.personal;
  }

  String get label => this == TaskType.assigned ? 'Assigned' : 'Personal';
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

class TaskItem {
  const TaskItem({
    required this.taskId,
    required this.title,
    required this.description,
    required this.startAt,
    required this.endAt,
    required this.type,
    required this.status,
    required this.ownerId,
    required this.creatorId,
    this.assigneeId,
    this.assigneeName,
    this.creatorName,
  });

  final String taskId;
  final String title;
  final String description;
  final DateTime startAt;
  final DateTime endAt;
  final TaskType type;
  final TaskStatus status;
  final String ownerId;
  final String creatorId;
  final String? assigneeId;
  final String? assigneeName;
  final String? creatorName;

  bool get isPersonal => type == TaskType.personal;
  bool get isAssigned => type == TaskType.assigned;

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    return TaskItem(
      taskId: json['taskId'] as String,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      startAt: DateTime.parse(json['startAt'] as String).toLocal(),
      endAt: DateTime.parse(json['endAt'] as String).toLocal(),
      type: TaskType.fromApi(json['type'] as String),
      status: TaskStatus.fromApi((json['status'] as String?) ?? 'PENDING'),
      ownerId: json['ownerId'] as String,
      creatorId: json['creatorId'] as String,
      assigneeId: json['assigneeId'] as String?,
      assigneeName: json['assigneeName'] as String?,
      creatorName: json['creatorName'] as String?,
    );
  }
}
