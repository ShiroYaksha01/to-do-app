import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/label/presentation/screens/label_detail_screen.dart';
import '../../features/project/presentation/screens/project_tasks_screen.dart';
import '../../features/stats/presentation/screens/stats_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/settings/presentation/screens/onboarding_screen.dart';
import '../../features/task/presentation/screens/task_detail_screen.dart';
import '../../shared/widgets/main_layout.dart';
import '../../shared/providers/settings_provider.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Watch settings to reactively redirect on onboarding status changes
  final settings = ref.watch(settingsProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final onboardingCompleted = settings.onboardingCompleted;
      final isOnboardingPath = state.matchedLocation == '/onboarding';

      if (!onboardingCompleted) {
        return '/onboarding';
      }

      if (onboardingCompleted && isOnboardingPath) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const MainLayout(),
      ),
      GoRoute(
        path: '/task-detail/:id',
        builder: (context, state) {
          final taskId = state.pathParameters['id'] ?? 'new';
          final projectId = state.uri.queryParameters['projectId'];
          final labelId = state.uri.queryParameters['labelId'];
          return TaskDetailScreen(
            taskId: taskId,
            initialProjectId: projectId,
            initialLabelId: labelId,
          );
        },
      ),
      GoRoute(
        path: '/project-tasks/:id',
        builder: (context, state) {
          final projectId = state.pathParameters['id']!;
          return ProjectTasksScreen(projectId: projectId);
        },
      ),
      GoRoute(
        path: '/label-detail/:id',
        builder: (context, state) {
          final labelId = state.pathParameters['id']!;
          return LabelDetailScreen(labelId: labelId);
        },
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/stats',
        builder: (context, state) => const StatsScreen(),
      ),
    ],
  );
});
