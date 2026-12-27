import 'package:sqflite/sqflite.dart';
import '../../models/pasto_entity.dart';
import '../db_service.dart';

class PastoRepository {

  final DBService _dbService = DBService.instance;
  Future<void> inserisciPasto(PastoEntity pasto) async {
    final db = await _dbService.database;
    await db.insert(
      'pasto',
      pasto.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }
  Future<void> eliminaPasto(int id) async {
    final db = await _dbService.database;
    await db.delete('pasto', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<PastoEntity>> getPastiByData(String data) async {
    final db = await _dbService.database;
    final maps = await db.query('pasto', where: 'data = ?', whereArgs: [data]);
    return maps.map((m) => PastoEntity.fromMap(m)).toList();
  }

  Future<PastoEntity?> getPastoByDescrizioneDataTipo(String descrizione, String data, String tipo) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'pasto',
      where: 'descrizione = ? AND data = ? AND tipo = ?',
      whereArgs: [descrizione, data, tipo],
    );
    if (maps.isNotEmpty) {
      return PastoEntity.fromMap(maps.first);
    }
    return null;
  }

  /// Recupera tutti i pasti (usato per i suggerimenti, preferiti, recenti, ecc.)
  Future<List<PastoEntity>> getAllPasti() async {
    final db = await _dbService.database;
    final result = await db.query('pasto');
    return result.map((m) => PastoEntity.fromMap(m)).toList();
  }

  /// Calorie totali giornaliere
  Future<int> getKcalTotaliByData(String data) async {
    final db = await _dbService.database;
    final result = await db.rawQuery('SELECT SUM(calorie) as total FROM pasto WHERE data = ?', [data]);
    return result.first['total'] != null ? result.first['total'] as int : 0;
  }

  Future<double> getCarboTotaliByData(String data) async {
    final db = await _dbService.database;
    final result = await db.rawQuery('SELECT SUM(carboidrati) as total FROM pasto WHERE data = ?', [data]);
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getProteineTotaliByData(String data) async {
    final db = await _dbService.database;
    final result = await db.rawQuery('SELECT SUM(proteine) as total FROM pasto WHERE data = ?', [data]);
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getGrassiTotaliByData(String data) async {
    final db = await  _dbService.database;
    final result = await db.rawQuery('SELECT SUM(grassi) as total FROM pasto WHERE data = ?', [data]);
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Aggiorna lo stato di preferito
  Future<void> aggiornaPreferito(int id, bool nuovoStato) async {
    final db = await _dbService.database;
    await db.update(
      'pasto',
      {'preferito': nuovoStato ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Aggiorna la frequenza del pasto
  Future<void> aggiornaFrequenza(int id, int nuovaFrequenza) async {
    final db = await _dbService.database;
    await db.update(
      'pasto',
      {'frequenza': nuovaFrequenza},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Restituisce tutti i pasti recenti (ordinati per data decrescente)
  Future<List<PastoEntity>> getRecenti() async {
    final db = await _dbService.database;
    final result = await db.query('pasto', orderBy: 'data DESC');
    return result.map((m) => PastoEntity.fromMap(m)).toList();
  }

  /// Restituisce solo i preferiti
  Future<List<PastoEntity>> getPreferiti() async {
    final db = await _dbService.database;
    final result = await db.query(
      'pasto',
      where: 'preferito = ?',
      whereArgs: [1],
      orderBy: 'data DESC',
    );
    return result.map((m) => PastoEntity.fromMap(m)).toList();
  }

  /// Restituisce solo i pasti frequenti (frequenza >= 3)
  Future<List<PastoEntity>> getFrequenti() async {
    final db = await _dbService.database;
    final result = await db.query(
      'pasto',
      where: 'frequenza >= ?',
      whereArgs: [3],
      orderBy: 'frequenza DESC',
    );
    return result.map((m) => PastoEntity.fromMap(m)).toList();
  }

  Future<void> aggiornaPreferitoPerDescrizione(String descrizione, bool nuovoStato) async {
    final db = await _dbService.database;
    await db.update(
      'pasto',
      {'preferito': nuovoStato ? 1 : 0},
      where: 'descrizione = ?',
      whereArgs: [descrizione],
    );


  }


}
