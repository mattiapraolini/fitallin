import '../db_service.dart';
import 'package:sqflite/sqflite.dart';
import '../../models/acqua_entity.dart';

class AcquaRepository {

  final DBService _dbService = DBService.instance;

  Future<void> upsert(AcquaEntity acqua) async {
    final db = await _dbService.database;
    await db.insert(
      'acqua',
      acqua.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<double> getAcquaByData(String data) async {
    final db = await _dbService.database;
    final result = await db.query(
      'acqua',
      where: 'data = ?',
      whereArgs: [data],
      limit: 1,
    );

    if (result.isEmpty) return 0.0;
    return result.first['quantita'] as double;
  }
}
