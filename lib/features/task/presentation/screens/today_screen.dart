import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/providers/filter_provider.dart';
import '../../../../shared/providers/task_provider.dart';
import '../widgets/task_card.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tasksAsync = ref.watch(taskListProvider);

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
      data: (tasks) {
        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

        // Filter: Active task due today
        final todayTasks = tasks.where((task) {
          if (task.isCompleted || task.dueDate == null) return false;
          return task.dueDate!.isAfter(todayStart.subtract(const Duration(microseconds: 1))) &&
              task.dueDate!.isBefore(todayEnd.add(const Duration(microseconds: 1)));
        }).toList();

        // Filter: Overdue tasks (incomplete and due date before today)
        final overdueTasks = tasks.where((task) {
          if (task.isCompleted || task.dueDate == null) return false;
          return task.dueDate!.isBefore(todayStart);
        }).toList();

        return Column(
          children: [
            // 1. Overdue Banner (if any)
            if (overdueTasks.isNotEmpty)
              GestureDetector(
                onTap: () {
                  // Set status filter to 'overdue' and open 'All Tasks' page
                  // Wait! In our main_layout.dart, All Tasks is at index 1.
                  // Since we are inside the Shell and switching pages via state,
                  // we can trigger the filter to show overdue tasks!
                  ref.read(filterProvider.notifier).resetFilters();
                  ref.read(filterProvider.notifier).setStatus('overdue');
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Switched to All Tasks, filtered by Overdue.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                child: Container(
                  width: double.infinity,
                  color: const Color(0xFFF44336), // Urgent Red
                  padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.white),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'You have ${overdueTasks.length} overdue task${overdueTasks.length > 1 ? 's' : ''}!',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Text(
                        'RESOLVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // 2. Today's tasks list
            Expanded(
              child: todayTasks.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.done_all_rounded,
                            size: 80,
                            color: const Color(0xFF4CAF50).withOpacity(0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'All caught up for today!',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Relax, or add a task with the button below.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.4),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: todayTasks.length,
                      itemBuilder: (context, index) {
                        return TaskCard(task: todayTasks[index]);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
