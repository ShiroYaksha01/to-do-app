import '../../../../core/utils/database_helper.dart';
import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';

class ProjectRepositoryImpl implements ProjectRepository {
  final DatabaseHelper _dbHelper;

  ProjectRepositoryImpl({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  @override
  Future<List<Project>> getProjects() async {
    final db = await _dbHelper.database;
    final maps = await db.query('projects');
    return maps.map((map) => Project.fromMap(map)).toList();
  }

  @override
  Future<Project?> getProjectById(String id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'projects',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Project.fromMap(maps.first);
    }
    return null;
  }

  @override
  Future<void> createProject(Project project) async {
    final db = await _dbHelper.database;
    await db.insert(
      'projects',
      project.toMap(),
    );
  }

  @override
  Future<void> updateProject(Project project) async {
    final db = await _dbHelper.database;
    await db.update(
      'projects',
      project.toMap(),
      where: 'id = ?',
      whereArgs: [project.id],
    );
  }

  @override
  Future<void> deleteProject(String id) async {
    // Note: SQLite foreign key action ON DELETE SET NULL will set project_id to NULL on tasks.
    final db = await _dbHelper.database;
    await db.delete(
      'projects',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
