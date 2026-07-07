import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('maxvp_todo.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
      onConfigure: _onConfigure,
    );
  }

  Future _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future _createDB(Database db, int version) async {
    const textType = 'TEXT NOT NULL';
    const textNullableType = 'TEXT';
    const integerType = 'INTEGER NOT NULL';
    const integerNullableType = 'INTEGER';

    // 1. Projects Table
    await db.execute('''
      CREATE TABLE projects (
        id $textType PRIMARY KEY,
        name $textType,
        icon_code_point $integerType,
        color_hex $textType
      )
    ''');

    // 2. Labels Table
    await db.execute('''
      CREATE TABLE labels (
        id $textType PRIMARY KEY,
        name $textType,
        color_hex $textType
      )
    ''');

    // 3. Tasks Table
    await db.execute('''
      CREATE TABLE tasks (
        id $textType PRIMARY KEY,
        title $textType,
        description $textNullableType,
        due_date $integerNullableType,
        priority $textType,
        project_id $textNullableType,
        is_completed $integerType,
        created_at $integerType,
        recurrence $textNullableType,
        FOREIGN KEY (project_id) REFERENCES projects (id) ON DELETE SET NULL
      )
    ''');

    // 4. Subtasks Table
    await db.execute('''
      CREATE TABLE subtasks (
        id $textType PRIMARY KEY,
        task_id $textType,
        title $textType,
        is_completed $integerType,
        position $integerType,
        FOREIGN KEY (task_id) REFERENCES tasks (id) ON DELETE CASCADE
      )
    ''');

    // 5. Task Labels Table (Many-to-Many)
    await db.execute('''
      CREATE TABLE task_labels (
        task_id $textType,
        label_id $textType,
        PRIMARY KEY (task_id, label_id),
        FOREIGN KEY (task_id) REFERENCES tasks (id) ON DELETE CASCADE,
        FOREIGN KEY (label_id) REFERENCES labels (id) ON DELETE CASCADE
      )
    ''');

    // 6. Reminders Table (A task can have multiple reminder dates/times)
    await db.execute('''
      CREATE TABLE reminders (
        id $textType PRIMARY KEY,
        task_id $textType,
        reminder_time $integerType,
        FOREIGN KEY (task_id) REFERENCES tasks (id) ON DELETE CASCADE
      )
    ''');

    // Pre-populate database with default "Inbox" project and some initial projects/labels
    await db.insert('projects', {
      'id': 'inbox',
      'name': 'Inbox',
      'icon_code_point': 58197, // Icons.inbox.codePoint is 0xe355 (58197)
      'color_hex': '#3B63F7',
    });

    await db.insert('projects', {
      'id': 'work',
      'name': 'Work',
      'icon_code_point': 58913, // Icons.work.codePoint is 0xe621 (58913)
      'color_hex': '#FF9800',
    });

    await db.insert('projects', {
      'id': 'personal',
      'name': 'Personal',
      'icon_code_point': 57926, // Icons.home.codePoint is 0xe286 (57926)
      'color_hex': '#4CAF50',
    });

    // Populate some default labels
    await db.insert('labels', {
      'id': 'label_urgent',
      'name': 'Urgent',
      'color_hex': '#F44336',
    });
    await db.insert('labels', {
      'id': 'label_easy',
      'name': 'Quick Fix',
      'color_hex': '#2196F3',
    });
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
    }
  }
}
