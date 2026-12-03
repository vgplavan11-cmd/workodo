import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task.dart';
import '../models/user.dart';
import '../repositories/user_repository.dart';
import 'auth_provider.dart';
import 'calendar_provider.dart';

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(client: ref.watch(dioClientProvider));
});

final teamMembersProvider = FutureProvider<List<AppUser>>((ref) async {
  final auth = ref.watch(authStateProvider);
  if (!auth.isTeamLead) return const [];
  return ref.watch(userRepositoryProvider).listUsers();
});

class TeamAssignedFilter {
  const TeamAssignedFilter({
    required this.from,
    required this.to,
    this.memberId,
  });

  final DateTime from;
  final DateTime to;
  final String? memberId;

  TeamAssignedFilter copyWith({
    DateTime? from,
    DateTime? to,
    String? memberId,
    bool clearMember = false,
  }) {
    return TeamAssignedFilter(
      from: from ?? this.from,
      to: to ?? this.to,
      memberId: clearMember ? null : (memberId ?? this.memberId),
    );
  }
}

final teamAssignedFilterProvider = StateProvider<TeamAssignedFilter>((ref) {
  final now = DateTime.now();
  return TeamAssignedFilter(
    from: DateTime(now.year, now.month, 1),
    to: DateTime(now.year, now.month + 1, 0),
  );
});

final teamAssignedTasksProvider = FutureProvider<List<TaskItem>>((ref) async {
  final auth = ref.watch(authStateProvider);
  if (!auth.isTeamLead) return const [];
  final filter = ref.watch(teamAssignedFilterProvider);
  return ref.watch(taskRepositoryProvider).getTeamAssignedTasks(
        from: filter.from,
        to: filter.to,
        memberId: filter.memberId,
      );
});
