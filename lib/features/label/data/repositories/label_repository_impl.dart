import '../../../../core/utils/database_helper.dart';
import '../../domain/entities/label.dart';
import '../../domain/repositories/label_repository.dart';

class LabelRepositoryImpl implements LabelRepository {
  final DatabaseHelper _dbHelper;

  LabelRepositoryImpl({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  @override
  Future<List<Label>> getLabels() async {
    final db = await _dbHelper.database;
    final maps = await db.query('labels');
    return maps.map((map) => Label.fromMap(map)).toList();
  }

  @override
  Future<Label?> getLabelById(String id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'labels',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Label.fromMap(maps.first);
    }
    return null;
  }

  @override
  Future<void> createLabel(Label label) async {
    final db = await _dbHelper.database;
    await db.insert(
      'labels',
      label.toMap(),
    );
  }

  @override
  Future<void> updateLabel(Label label) async {
    final db = await _dbHelper.database;
    await db.update(
      'labels',
      label.toMap(),
      where: 'id = ?',
      whereArgs: [label.id],
    );
  }

  @override
  Future<void> deleteLabel(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'labels',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
