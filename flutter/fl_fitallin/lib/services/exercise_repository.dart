import '../models/exercise.dart';
import 'db_service.dart';

class ExerciseRepository {
  ExerciseRepository({DBService? dbService})
      : _dbService = dbService ?? DBService.instance;

  final DBService _dbService;
  static const _table = 'exercises';

  // ------------------------- Mapping ------------------------------

  Exercise _fromRow(Map<String, Object?> r) => Exercise(
    id: r['id'] as int?,
    name: (r['name'] as String?) ?? '',
    muscleGroup: (r['muscleGroup'] as String?) ?? '',
    description: (r['description'] as String?) ?? '',
    imageUri: r['imageUri'] as String?,
    gifUri: r['gifUri'] as String?,
    recovery: r['recovery'] as int?,
    isCustom: ((r['isCustom'] as int?) ?? 0) == 1,
  );

  Map<String, Object?> _toRow(Exercise e) => {
    if (e.id != null) 'id': e.id,
    'name': e.name,
    'muscleGroup': e.muscleGroup,
    'description': e.description,
    'imageUri': e.imageUri,
    'gifUri': e.gifUri,
    'recovery': e.recovery,
    'isCustom': e.isCustom ? 1 : 0,
  };

  // --------------------------- Letture -------------------------------------

  Future<List<Exercise>> getAll({
    String? search,
    String orderBy = 'name COLLATE NOCASE ASC',
  }) async {
    final db = await _dbService.database;

    String? where;
    List<Object?>? whereArgs;
    if (search != null && search.trim().isNotEmpty) {
      where = 'LOWER(name) LIKE ?';
      whereArgs = ['%${search.toLowerCase()}%'];
    }

    final rows = await db.query(
      _table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
    );

    return rows.map(_fromRow).toList();
  }

  Future<List<Exercise>> loadByMuscleGroup(String group) async {
    final db = await _dbService.database;
    final rows = await db.query(
      _table,
      where: 'LOWER(muscleGroup) = ?',
      whereArgs: [group.toLowerCase()],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<List<Exercise>> loadCustomExercises() async {
    final db = await _dbService.database;
    final rows = await db.query(
      _table,
      where: 'isCustom = 1',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<Exercise?> getById(int id) async {
    final db = await _dbService.database;
    final rows = await db.query(
      _table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _fromRow(rows.first);
  }

  // --------------------------- CRUD Utente -----------------------------------

  Future<int> addExercise(Exercise newExercise) async {
    final db = await _dbService.database;
    final data = _toRow(newExercise.copyWith(isCustom: true))
      ..remove('id');
    return db.insert(_table, data);
  }

  Future<int> updateExercise(Exercise updatedExercise) async {
    if (updatedExercise.id == null) {
      throw ArgumentError('updateExercise richiede un Exercise con id != null');
    }
    final db = await _dbService.database;
    return db.update(
      _table,
      _toRow(updatedExercise),
      where: 'id = ?',
      whereArgs: [updatedExercise.id],
    );
  }

  Future<int> deleteExercise(int id) async {
    final db = await _dbService.database;
    return db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }
}