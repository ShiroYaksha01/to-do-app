import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../shared/providers/task_provider.dart';
import '../../domain/entities/task.dart';

class TaskCard extends ConsumerWidget {
  final Task task;

  const TaskCard({
    super.key,
    required this.task,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Formatting date
    String? dueDateString;
    if (task.dueDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final taskDay = DateTime(task.dueDate!.year, task.dueDate!.month, task.dueDate!.day);

      if (taskDay == today) {
        dueDateString = 'Today';
        if (task.dueDate!.hour != 0 || task.dueDate!.minute != 0) {
          dueDateString += ' at ${DateFormat.jm().format(task.dueDate!)}';
        }
      } else if (taskDay == today.add(const Duration(days: 1))) {
        dueDateString = 'Tomorrow';
        if (task.dueDate!.hour != 0 || task.dueDate!.minute != 0) {
          dueDateString += ' at ${DateFormat.jm().format(task.dueDate!)}';
        }
      } else {
        dueDateString = DateFormat('MMM d, yyyy').format(task.dueDate!);
        if (task.dueDate!.hour != 0 || task.dueDate!.minute != 0) {
          dueDateString += ' at ${DateFormat.jm().format(task.dueDate!)}';
        }
      }
    }

    final isOverdue = task.isOverdue;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 16.0),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2640) : const Color(0xFFF9FAFF),
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10.0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.0),
        child: Slidable(
          key: ValueKey(task.id),
          startActionPane: ActionPane(
            motion: const DrawerMotion(),
            dismissible: DismissiblePane(
              onDismissed: () {
                ref.read(taskListProvider.notifier).toggleTaskCompletion(task.id);
              },
            ),
            children: [
              SlidableAction(
                onPressed: (context) {
                  ref.read(taskListProvider.notifier).toggleTaskCompletion(task.id);
                },
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                icon: task.isCompleted ? Icons.undo : Icons.check,
                label: task.isCompleted ? 'Undo' : 'Complete',
              ),
            ],
          ),
          endActionPane: ActionPane(
            motion: const DrawerMotion(),
            dismissible: DismissiblePane(
              onDismissed: () {
                ref.read(taskListProvider.notifier).deleteTask(task.id);
              },
            ),
            children: [
              SlidableAction(
                onPressed: (context) {
                  _showDeleteConfirmDialog(context, ref);
                },
                backgroundColor: const Color(0xFFF44336),
                foregroundColor: Colors.white,
                icon: Icons.delete,
                label: 'Delete',
              ),
            ],
          ),
          child: InkWell(
            onTap: () => context.push('/task-detail/${task.id}'),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Checkbox
                      Transform.scale(
                        scale: 1.1,
                        child: Checkbox(
                          value: task.isCompleted,
                          activeColor: const Color(0xFF4CAF50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          onChanged: (_) {
                            ref
                                .read(taskListProvider.notifier)
                                .toggleTaskCompletion(task.id);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Title and description
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: task.isCompleted
                                    ? theme.colorScheme.onSurface.withOpacity(0.4)
                                    : theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (task.description != null &&
                                task.description!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                task.description!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                                  decoration: task.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Priority Dot or Chip
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: task.priority.color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: task.priority.color.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          task.priority.displayName,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: task.priority.color,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Subtask progress bar
                  if (task.subtasks.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: task.subtaskProgress,
                              backgroundColor: theme.colorScheme.outline.withOpacity(0.2),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                task.subtaskProgress == 1.0
                                    ? const Color(0xFF4CAF50)
                                    : theme.colorScheme.primary,
                              ),
                              minHeight: 6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${(task.subtaskProgress * 100).toInt()}%',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Footer containing reminders, projects, labels, due date
                  if (task.dueDate != null ||
                      task.recurrence != null ||
                      task.reminders.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Left side metadata: Due date, Recurring, Reminder icons
                        Row(
                          children: [
                            if (task.dueDate != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isOverdue
                                      ? const Color(0xFFF44336).withOpacity(0.1)
                                      : theme.colorScheme.primary.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      size: 12,
                                      color: isOverdue
                                          ? const Color(0xFFF44336)
                                          : theme.colorScheme.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      dueDateString!,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: isOverdue
                                            ? const Color(0xFFF44336)
                                            : theme.colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (task.recurrence != null) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.replay,
                                  size: 12,
                                  color: theme.colorScheme.secondary,
                                ),
                              ),
                            ],
                            if (task.reminders.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF9800).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.notifications_active_outlined,
                                  size: 12,
                                  color: Color(0xFFFF9800),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(taskListProvider.notifier).deleteTask(task.id);
              Navigator.of(context).pop();
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
