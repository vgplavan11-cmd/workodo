import 'package:intl/intl.dart';
import '../core/network/dio_client.dart';
import '../core/notifications/notification_scheduler_service.dart';
import '../models/task.dart';

class TaskRepository {
  TaskRepository({required this.client});

  final DioClient client;
  static final _dateFmt = DateFormat('yyyy-MM-dd');

  Future<List<TaskItem>> getCalendarTasks({
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        '/calendar',
        queryParameters: {
          'from': _dateFmt.format(from),
          'to': _dateFmt.format(to),
        },
      );
      final list = response.data!['tasks'] as List<dynamic>;
      return list.map((e) => TaskItem.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<List<TaskItem>> getTeamAssignedTasks({
    required DateTime from,
    required DateTime to,
    String? memberId,
  }) async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        '/team/assigned',
        queryParameters: {
          'from': _dateFmt.format(from),
          'to': _dateFmt.format(to),
          if (memberId != null && memberId.isNotEmpty) 'memberId': memberId,
        },
      );
      final list = response.data!['tasks'] as List<dynamic>;
      return list.map((e) => TaskItem.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<TaskItem> getTaskById(String taskId) async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>('/tasks/$taskId');
      final item = TaskItem.fromJson(response.data!['task'] as Map<String, dynamic>);
      await NotificationSchedulerService.instance.scheduleForItem(item);
      return item;
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<TaskItem> createTask({
    required String title,
    required String description,
    required DateTime startAt,
    required DateTime endAt,
    required TaskType type,
    TaskPriority priority = TaskPriority.medium,
    int? alertBeforeMinutes,
    String? assigneeId,
  }) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
        '/tasks',
        data: {
          'title': title.trim(),
          'description': description.trim(),
          'startAt': startAt.toUtc().toIso8601String(),
          'endAt': endAt.toUtc().toIso8601String(),
          'type': type.apiValue,
          'priority': priority.apiValue,
          if (alertBeforeMinutes != null) 'alertBeforeMinutes': alertBeforeMinutes,
          if (assigneeId != null) 'assigneeId': assigneeId,
        },
      );
      final item = TaskItem.fromJson(response.data!['task'] as Map<String, dynamic>);
      await NotificationSchedulerService.instance.scheduleForItem(item);
      return item;
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<TaskItem> createMeeting({
    required String title,
    String? meetingUrl,
    required DateTime startAt,
    required DateTime endAt,
    required AudienceType audienceType,
    List<String> attendeeIds = const [],
    String description = '',
    int? alertBeforeMinutes = 15,
  }) async {
    try {
      final trimmedUrl = meetingUrl?.trim();
      final response = await client.dio.post<Map<String, dynamic>>(
        '/meetings',
        data: {
          'title': title.trim(),
          'description': description.trim(),
          if (trimmedUrl != null && trimmedUrl.isNotEmpty) 'meetingUrl': trimmedUrl,
          'startAt': startAt.toUtc().toIso8601String(),
          'endAt': endAt.toUtc().toIso8601String(),
          'audienceType': audienceType.apiValue,
          if (audienceType == AudienceType.selected) 'attendeeIds': attendeeIds,
          if (alertBeforeMinutes != null) 'alertBeforeMinutes': alertBeforeMinutes,
        },
      );
      final item = TaskItem.fromJson(response.data!['task'] as Map<String, dynamic>);
      await NotificationSchedulerService.instance.scheduleForItem(item);
      return item;
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<TaskItem> updateTask(
    String taskId, {
    String? title,
    String? description,
    DateTime? startAt,
    DateTime? endAt,
    TaskStatus? status,
    TaskPriority? priority,
    int? alertBeforeMinutes,
    bool clearAlert = false,
    String? assigneeId,
  }) async {
    try {
      final response = await client.dio.patch<Map<String, dynamic>>(
        '/tasks/$taskId',
        data: {
          if (title != null) 'title': title.trim(),
          if (description != null) 'description': description.trim(),
          if (startAt != null) 'startAt': startAt.toUtc().toIso8601String(),
          if (endAt != null) 'endAt': endAt.toUtc().toIso8601String(),
          if (status != null) 'status': status.apiValue,
          if (priority != null) 'priority': priority.apiValue,
          if (clearAlert)
            'alertBeforeMinutes': null
          else if (alertBeforeMinutes != null)
            'alertBeforeMinutes': alertBeforeMinutes,
          if (assigneeId != null) 'assigneeId': assigneeId,
        },
      );
      final item = TaskItem.fromJson(response.data!['task'] as Map<String, dynamic>);
      await NotificationSchedulerService.instance.scheduleForItem(item);
      return item;
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<void> deleteTask(String taskId) async {
    try {
      await client.dio.delete<void>('/tasks/$taskId');
      await NotificationSchedulerService.instance.cancelForTask(taskId);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}
