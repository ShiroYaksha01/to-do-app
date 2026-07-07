import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/task/domain/entities/task.dart';
import 'task_provider.dart';

class DayCompletionData {
  final DateTime date;
  final int createdCount;
  final int completedCount;

  const DayCompletionData({
    required this.date,
    required this.createdCount,
    required this.completedCount,
  });
}

class StatsState {
  final int completedLast7Days;
  final int createdLast7Days;
  final int completedLast30Days;
  final int createdLast30Days;
  final int currentStreak;
  final Map<String, int> tasksPerProject; // projectID -> count
  final Map<String, int> tasksPerLabel; // labelID -> count
  final List<DayCompletionData> weeklyCompletionData; // 7 days of data

  const StatsState({
    required this.completedLast7Days,
    required this.createdLast7Days,
    required this.completedLast30Days,
    required this.createdLast30Days,
    required this.currentStreak,
    required this.tasksPerProject,
    required this.tasksPerLabel,
    required this.weeklyCompletionData,
  });

  factory StatsState.initial() {
    return const StatsState(
      completedLast7Days: 0,
      createdLast7Days: 0,
      completedLast30Days: 0,
      createdLast30Days: 0,
      currentStreak: 0,
      tasksPerProject: {},
      tasksPerLabel: {},
      weeklyCompletionData: [],
    );
  }
}

final statsProvider = Provider<StatsState>((ref) {
  final tasksAsync = ref.watch(taskListProvider);

  return tasksAsync.maybeWhen(
    data: (tasks) {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      
      // Helper for date subtraction
      DateTime getStartOfDay(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

      // 1. Date limits
      final sevenDaysAgo = todayStart.subtract(const Duration(days: 6)); // 7 days including today
      final thirtyDaysAgo = todayStart.subtract(const Duration(days: 29)); // 30 days including today

      int completed7 = 0;
      int created7 = 0;
      int completed30 = 0;
      int created30 = 0;

      // 2. Project counts & Label counts
      final Map<String, int> projectCounts = {};
      final Map<String, int> labelCounts = {};

      // 3. Weekly Completion Data (day-by-day mapping)
      final List<DateTime> last7Days = List.generate(
        7,
        (index) => todayStart.subtract(Duration(days: 6 - index)),
      );
      final Map<DateTime, int> createdPerDay = {for (var d in last7Days) d: 0};
      final Map<DateTime, int> completedPerDay = {for (var d in last7Days) d: 0};

      // 4. Streak calculations helpers
      // Group completed tasks by completion date (simulated as the due date or created date?
      // Since we don't have a separate completed_at date in the schema from the PRD,
      // we can use the task's due_date or fallback to created_at if due_date is null.
      // Wait, let's look at the database schema: tasks table does not have completed_at.
      // So if completed, we can check if it is completed. We can use the created_at as a proxy,
      // or we can assume it was completed on its due date or created date.
      // To be safe and accurate, let's group all completed tasks by their created_at date or due_date.
      // Actually, since tasks are completed, using their due_date or created_at is standard,
      // let's use the date of the task. If the task is completed and its due_date is set, use due_date.
      // Otherwise, use created_at.
      final Set<DateTime> completedDates = {};

      for (final task in tasks) {
        final createdDay = getStartOfDay(task.createdAt);
        
        // created counting
        if (createdDay.isAfter(sevenDaysAgo.subtract(const Duration(seconds: 1)))) {
          created7++;
        }
        if (createdDay.isAfter(thirtyDaysAgo.subtract(const Duration(seconds: 1)))) {
          created30++;
        }

        // Add to weekly created map
        if (createdPerDay.containsKey(createdDay)) {
          createdPerDay[createdDay] = createdPerDay[createdDay]! + 1;
        }

        // Project breakdown
        final projId = task.projectId ?? 'inbox';
        projectCounts[projId] = (projectCounts[projId] ?? 0) + 1;

        // Label breakdown
        for (final labelId in task.labelIds) {
          labelCounts[labelId] = (labelCounts[labelId] ?? 0) + 1;
        }

        if (task.isCompleted) {
          final compDay = getStartOfDay(task.dueDate ?? task.createdAt);
          completedDates.add(compDay);

          if (compDay.isAfter(sevenDaysAgo.subtract(const Duration(seconds: 1)))) {
            completed7++;
          }
          if (compDay.isAfter(thirtyDaysAgo.subtract(const Duration(seconds: 1)))) {
            completed30++;
          }

          // Add to weekly completed map
          if (completedPerDay.containsKey(compDay)) {
            completedPerDay[compDay] = completedPerDay[compDay]! + 1;
          }
        }
      }

      // 5. Build weekly completion list
      final List<DayCompletionData> weeklyData = last7Days.map((date) {
        return DayCompletionData(
          date: date,
          createdCount: createdPerDay[date] ?? 0,
          completedCount: completedPerDay[date] ?? 0,
        );
      }).toList();

      // 6. Calculate Streak (at least one task completed on consecutive days)
      int streak = 0;
      DateTime checkDate = todayStart;
      
      // If no tasks completed today, check if yesterday had completions to keep the streak active
      if (!completedDates.contains(checkDate)) {
        checkDate = checkDate.subtract(const Duration(days: 1));
      }

      while (completedDates.contains(checkDate)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      }

      return StatsState(
        completedLast7Days: completed7,
        createdLast7Days: created7,
        completedLast30Days: completed30,
        createdLast30Days: created30,
        currentStreak: streak,
        tasksPerProject: projectCounts,
        tasksPerLabel: labelCounts,
        weeklyCompletionData: weeklyData,
      );
    },
    orElse: () => StatsState.initial(),
  );
});
