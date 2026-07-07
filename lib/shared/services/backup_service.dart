import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/utils/database_helper.dart';

class BackupService {
  static final BackupService instance = BackupService._internal();

  BackupService._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Exports database contents to JSON and opens the native share sheet
  Future<void> exportBackup() async {
    final db = await _dbHelper.database;

    final projects = await db.query('projects');
    final labels = await db.query('labels');
    final tasks = await db.query('tasks');
    final subtasks = await db.query('subtasks');
    final taskLabels = await db.query('task_labels');
    final reminders = await db.query('reminders');

    final backupData = {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'projects': projects,
      'labels': labels,
      'tasks': tasks,
      'subtasks': subtasks,
      'task_labels': taskLabels,
      'reminders': reminders,
    };

    final jsonString = json.encode(backupData);

    final tempDir = await getTemporaryDirectory();
    final backupFile = File('${tempDir.path}/maxvp_backup.json');
    await backupFile.writeAsString(jsonString);

    // Share the file via standard share sheet
    final xFile = XFile(backupFile.path, mimeType: 'application/json');
    await Share.shareXFiles([xFile], text: 'My MaxVP ToDo Backup');
  }

  /// Restores the database from a JSON backup string
  Future<bool> importBackup(String jsonString) async {
    try {
      final backupData = json.decode(jsonString) as Map<String, dynamic>;
      if (backupData['version'] != 1) {
        return false;
      }

      final db = await _dbHelper.database;

      await db.transaction((txn) async {
        // Clear all tables
        await txn.delete('reminders');
        await txn.delete('task_labels');
        await txn.delete('subtasks');
        await txn.delete('tasks');
        await txn.delete('labels');
        await txn.delete('projects');

        // Restore Projects
        final projects = backupData['projects'] as List<dynamic>;
        for (final p in projects) {
          await txn.insert('projects', p as Map<String, dynamic>);
        }

        // Restore Labels
        final labels = backupData['labels'] as List<dynamic>;
        for (final l in labels) {
          await txn.insert('labels', l as Map<String, dynamic>);
        }

        // Restore Tasks
        final tasks = backupData['tasks'] as List<dynamic>;
        for (final t in tasks) {
          await txn.insert('tasks', t as Map<String, dynamic>);
        }

        // Restore Subtasks
        final subtasks = backupData['subtasks'] as List<dynamic>;
        for (final s in subtasks) {
          await txn.insert('subtasks', s as Map<String, dynamic>);
        }

        // Restore Task Labels
        final taskLabels = backupData['task_labels'] as List<dynamic>;
        for (final tl in taskLabels) {
          await txn.insert('task_labels', tl as Map<String, dynamic>);
        }

        // Restore Reminders
        final reminders = backupData['reminders'] as List<dynamic>;
        for (final r in reminders) {
          await txn.insert('reminders', r as Map<String, dynamic>);
        }

        // Make sure default Inbox exists
        final inboxCheck = await txn.query('projects', where: 'id = ?', whereArgs: ['inbox']);
        if (inboxCheck.isEmpty) {
          await txn.insert('projects', {
            'id': 'inbox',
            'name': 'Inbox',
            'icon_code_point': 58197,
            'color_hex': '#3B63F7',
          });
        }
      });

      return true;
    } catch (e) {
      return false;
    }
  }
}
