import 'package:sqflite/sqflite.dart';
import '../../../../core/utils/database_helper.dart';
import '../../domain/entities/subtask.dart';
import '../../domain/entities/task.dart';
import '../../domain/repositories/task_repository.dart';

class TaskRepositoryImpl implements TaskRepository {
  final DatabaseHelper _dbHelper;

  TaskRepositoryImpl({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  @override
  Future<List<Task>> getTasks() async {
    final db = await _dbHelper.database;
    final taskMaps = await db.query('tasks', orderBy: 'created_at DESC');
    
    final List<Task> tasks = [];
    for (final map in taskMaps) {
      final taskId = map['id'] as String;
      
      // Load subtasks
      final subtaskMaps = await db.query(
        'subtasks',
        where: 'task_id = ?',
        whereArgs: [taskId],
        orderBy: 'position ASC',
      );
      final subtasks = subtaskMaps.map((m) => Subtask.fromMap(m)).toList();

      // Load labels
      final labelMaps = await db.query(
        'task_labels',
        columns: ['label_id'],
        where: 'task_id = ?',
        whereArgs: [taskId],
      );
      final labelIds = labelMaps.map((m) => m['label_id'] as String).toList();

      // Load reminders
      final reminderMaps = await db.query(
        'reminders',
        columns: ['reminder_time'],
        where: 'task_id = ?',
        whereArgs: [taskId],
        orderBy: 'reminder_time ASC',
      );
      final reminders = reminderMaps
          .map((m) => DateTime.fromMillisecondsSinceEpoch(m['reminder_time'] as int))
          .toList();

      tasks.add(
        Task.fromMap(
          map,
          subtasks: subtasks,
          labelIds: labelIds,
          reminders: reminders,
        ),
      );
    }
    return tasks;
  }

  @override
  Future<Task?> getTaskById(String id) async {
    final db = await _dbHelper.database;
    final taskMaps = await db.query(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (taskMaps.isEmpty) return null;
    final map = taskMaps.first;

    // Load subtasks
    final subtaskMaps = await db.query(
      'subtasks',
      where: 'task_id = ?',
      whereArgs: [id],
      orderBy: 'position ASC',
    );
    final subtasks = subtaskMaps.map((m) => Subtask.fromMap(m)).toList();

    // Load labels
    final labelMaps = await db.query(
      'task_labels',
      columns: ['label_id'],
      where: 'task_id = ?',
      whereArgs: [id],
    );
    final labelIds = labelMaps.map((m) => m['label_id'] as String).toList();

    // Load reminders
    final reminderMaps = await db.query(
      'reminders',
      columns: ['reminder_time'],
      where: 'task_id = ?',
      whereArgs: [id],
      orderBy: 'reminder_time ASC',
    );
    final reminders = reminderMaps
        .map((m) => DateTime.fromMillisecondsSinceEpoch(m['reminder_time'] as int))
        .toList();

    return Task.fromMap(
      map,
      subtasks: subtasks,
      labelIds: labelIds,
      reminders: reminders,
    );
  }

  @override
  Future<void> createTask(Task task) async {
    final db = await _dbHelper.database;
    
    await db.transaction((txn) async {
      // 1. Insert parent task
      await txn.insert(
        'tasks',
        task.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // 2. Insert subtasks
      for (int i = 0; i < task.subtasks.length; i++) {
        final subtask = task.subtasks[i];
        await txn.insert(
          'subtasks',
          subtask.toMap(task.id, i),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // 3. Insert label associations
      for (final labelId in task.labelIds) {
        await txn.insert(
          'task_labels',
          {'task_id': task.id, 'label_id': labelId},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // 4. Insert reminders
      for (final reminderTime in task.reminders) {
        final reminderId = '${task.id}_${reminderTime.millisecondsSinceEpoch}';
        await txn.insert(
          'reminders',
          {
            'id': reminderId,
            'task_id': task.id,
            'reminder_time': reminderTime.millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> updateTask(Task task) async {
    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      // 1. Update task details
      await txn.update(
        'tasks',
        task.toMap(),
        where: 'id = ?',
        whereArgs: [task.id],
      );

      // 2. Delete and recreate subtasks
      await txn.delete(
        'subtasks',
        where: 'task_id = ?',
        whereArgs: [task.id],
      );
      for (int i = 0; i < task.subtasks.length; i++) {
        final subtask = task.subtasks[i];
        await txn.insert(
          'subtasks',
          subtask.toMap(task.id, i),
        );
      }

      // 3. Delete and recreate label associations
      await txn.delete(
        'task_labels',
        where: 'task_id = ?',
        whereArgs: [task.id],
      );
      for (final labelId in task.labelIds) {
        await txn.insert(
          'task_labels',
          {'task_id': task.id, 'label_id': labelId},
        );
      }

      // 4. Delete and recreate reminders
      await txn.delete(
        'reminders',
        where: 'task_id = ?',
        whereArgs: [task.id],
      );
      for (final reminderTime in task.reminders) {
        final reminderId = '${task.id}_${reminderTime.millisecondsSinceEpoch}';
        await txn.insert(
          'reminders',
          {
            'id': reminderId,
            'task_id': task.id,
            'reminder_time': reminderTime.millisecondsSinceEpoch,
          },
        );
      }
    });
  }

  @override
  Future<void> deleteTask(String id) async {
    final db = await _dbHelper.database;
    // SQLite ON DELETE CASCADE will handle subtasks, task_labels, and reminders tables.
    await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
