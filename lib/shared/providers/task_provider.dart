import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../features/task/data/repositories/task_repository_impl.dart';
import '../../features/task/domain/entities/recurrence.dart';
import '../../features/task/domain/entities/subtask.dart';
import '../../features/task/domain/entities/task.dart';
import '../../features/task/domain/repositories/task_repository.dart';
import '../services/notification_service.dart';

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepositoryImpl();
});

class TaskListNotifier extends StateNotifier<AsyncValue<List<Task>>> {
  final TaskRepository _repository;
  final NotificationService _notificationService = NotificationService.instance;
  final _uuid = const Uuid();

  TaskListNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadTasks();
  }

  Future<void> loadTasks() async {
    state = const AsyncValue.loading();
    try {
      final tasks = await _repository.getTasks();
      state = AsyncValue.data(tasks);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addTask(Task task) async {
    try {
      await _repository.createTask(task);
      
      // Schedule reminders
      for (final reminder in task.reminders) {
        final id = _notificationService.getNotificationId(task.id, reminder);
        await _notificationService.scheduleTaskReminder(
          taskId: task.id,
          taskTitle: task.title,
          taskDescription: task.description,
          reminderTime: reminder,
          notificationId: id,
        );
      }

      await loadTasks();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> updateTask(Task task) async {
    try {
      // 1. Fetch current task from database to cancel old reminders
      final oldTask = await _repository.getTaskById(task.id);
      if (oldTask != null) {
        await _notificationService.cancelTaskNotifications(oldTask.id, oldTask.reminders);
      }

      // 2. Save updated task
      await _repository.updateTask(task);

      // 3. Schedule new reminders if task is not completed
      if (!task.isCompleted) {
        for (final reminder in task.reminders) {
          final id = _notificationService.getNotificationId(task.id, reminder);
          await _notificationService.scheduleTaskReminder(
            taskId: task.id,
            taskTitle: task.title,
            taskDescription: task.description,
            reminderTime: reminder,
            notificationId: id,
          );
        }
      }

      await loadTasks();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> deleteTask(String id) async {
    try {
      final task = await _repository.getTaskById(id);
      if (task != null) {
        await _notificationService.cancelTaskNotifications(task.id, task.reminders);
      }

      await _repository.deleteTask(id);
      await loadTasks();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> toggleTaskCompletion(String id) async {
    try {
      final task = await _repository.getTaskById(id);
      if (task == null) return;

      final bool newCompletedState = !task.isCompleted;
      final updatedTask = task.copyWith(isCompleted: newCompletedState);

      // Save toggled task
      await _repository.updateTask(updatedTask);

      // Cancel notifications if completed, or restore if marked incomplete
      if (newCompletedState) {
        await _notificationService.cancelTaskNotifications(task.id, task.reminders);

        // Handle Recurrence Pattern (Requirement 3.7)
        if (task.recurrence != null && task.dueDate != null) {
          final nextDueDate = task.recurrence!.getNextDueDate(task.dueDate!);
          
          // Construct reminders shifted relative to new due date
          final List<DateTime> nextReminders = [];
          for (final oldReminder in task.reminders) {
            final difference = oldReminder.difference(task.dueDate!);
            nextReminders.add(nextDueDate.add(difference));
          }

          // Uncheck all subtasks for new instance
          final nextSubtasks = task.subtasks
              .map((s) => Subtask(id: _uuid.v4(), title: s.title, isCompleted: false))
              .toList();

          final nextTask = Task(
            id: _uuid.v4(),
            title: task.title,
            description: task.description,
            dueDate: nextDueDate,
            priority: task.priority,
            projectId: task.projectId,
            labelIds: task.labelIds,
            createdAt: DateTime.now(),
            recurrence: task.recurrence,
            subtasks: nextSubtasks,
            reminders: nextReminders,
          );

          await _repository.createTask(nextTask);

          // Schedule reminders for new task instance
          for (final reminder in nextReminders) {
            final rId = _notificationService.getNotificationId(nextTask.id, reminder);
            await _notificationService.scheduleTaskReminder(
              taskId: nextTask.id,
              taskTitle: nextTask.title,
              taskDescription: nextTask.description,
              reminderTime: reminder,
              notificationId: rId,
            );
          }
        }
      } else {
        // Reschedule reminders if marked active again
        for (final reminder in task.reminders) {
          final id = _notificationService.getNotificationId(task.id, reminder);
          await _notificationService.scheduleTaskReminder(
            taskId: task.id,
            taskTitle: task.title,
            taskDescription: task.description,
            reminderTime: reminder,
            notificationId: id,
          );
        }
      }

      await loadTasks();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Skips the current occurrence of a recurring task without completing it.
  /// (Requirement 3.7: "Allow the user to skip one occurrence without deleting the entire series")
  Future<void> skipOccurrence(String id) async {
    try {
      final task = await _repository.getTaskById(id);
      if (task == null || task.recurrence == null || task.dueDate == null) return;

      final nextDueDate = task.recurrence!.getNextDueDate(task.dueDate!);

      // Shift reminders relative to new due date
      final List<DateTime> nextReminders = [];
      for (final oldReminder in task.reminders) {
        final difference = oldReminder.difference(task.dueDate!);
        nextReminders.add(nextDueDate.add(difference));
      }

      // Cancel old reminders
      await _notificationService.cancelTaskNotifications(task.id, task.reminders);

      final updatedTask = task.copyWith(
        dueDate: nextDueDate,
        reminders: nextReminders,
      );

      await _repository.updateTask(updatedTask);

      // Schedule new reminders
      for (final reminder in nextReminders) {
        final rId = _notificationService.getNotificationId(updatedTask.id, reminder);
        await _notificationService.scheduleTaskReminder(
          taskId: updatedTask.id,
          taskTitle: updatedTask.title,
          taskDescription: updatedTask.description,
          reminderTime: reminder,
          notificationId: rId,
        );
      }

      await loadTasks();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

final taskListProvider =
    StateNotifierProvider<TaskListNotifier, AsyncValue<List<Task>>>((ref) {
  final repository = ref.watch(taskRepositoryProvider);
  return TaskListNotifier(repository);
});
