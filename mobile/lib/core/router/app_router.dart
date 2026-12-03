import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/task.dart';
import '../../providers/auth_provider.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/calendar/calendar_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/tasks/create_personal_task_screen.dart';
import '../../screens/tasks/edit_personal_task_screen.dart';
import '../../screens/tasks/task_details_screen.dart';
import '../../screens/team/assign_task_screen.dart';
import '../../screens/team/create_member_screen.dart';
import '../../screens/team/edit_assigned_task_screen.dart';
import '../../screens/team/team_assigned_tasks_screen.dart';
import '../../screens/team/team_members_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.watch(authStateProvider.notifier);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: authNotifier.routerRefreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final location = state.matchedLocation;

      if (auth.isInitializing) {
        return location == '/splash' ? null : '/splash';
      }

      if (!auth.isAuthenticated) {
        return location == '/login' ? null : '/login';
      }

      if (location == '/login' || location == '/splash') {
        return '/calendar';
      }

      // Enforce Team Lead-only route guard on the client too
      final isLeadOnlyRoute =
          location.startsWith('/team') || location.endsWith('/edit-assigned');
      if (isLeadOnlyRoute && !auth.isTeamLead) {
        return '/calendar';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/calendar',
        builder: (context, state) => const CalendarScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/tasks/create-personal',
        builder: (context, state) {
          final initialDate = state.extra as DateTime?;
          return CreatePersonalTaskScreen(initialDate: initialDate);
        },
      ),
      GoRoute(
        path: '/tasks/:id',
        builder: (context, state) {
          final taskId = state.pathParameters['id']!;
          final task = state.extra as TaskItem?;
          return TaskDetailsScreen(taskId: taskId, initialTask: task);
        },
      ),
      GoRoute(
        path: '/tasks/:id/edit-personal',
        builder: (context, state) {
          final taskId = state.pathParameters['id']!;
          final task = state.extra as TaskItem?;
          return EditPersonalTaskScreen(taskId: taskId, initialTask: task);
        },
      ),
      GoRoute(
        path: '/tasks/:id/edit-assigned',
        builder: (context, state) {
          final taskId = state.pathParameters['id']!;
          final task = state.extra as TaskItem?;
          return EditAssignedTaskScreen(taskId: taskId, initialTask: task);
        },
      ),
      GoRoute(
        path: '/team/members',
        builder: (context, state) => const TeamMembersScreen(),
      ),
      GoRoute(
        path: '/team/members/create',
        builder: (context, state) => const CreateMemberScreen(),
      ),
      GoRoute(
        path: '/team/assigned',
        builder: (context, state) => const TeamAssignedTasksScreen(),
      ),
      GoRoute(
        path: '/team/assign',
        builder: (context, state) => const AssignTaskScreen(),
      ),
    ],
  );
});
