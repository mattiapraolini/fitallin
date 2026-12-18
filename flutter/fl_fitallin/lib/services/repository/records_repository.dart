import 'package:sqflite/sqflite.dart';
import '../../models/record_data.dart';
import '../db_service.dart';

class RecordsRepository {
  final DBService _dbService = DBService.instance;

  // -------------------
  // CRUD esistenti
  // -------------------

  // Inserisci un nuovo record
  Future<RecordData> insertRecord(RecordData record) async {
    final db = await _dbService.database;

    // 1) Dove stai scrivendo davvero?
    try { print('DB OPEN OK'); } catch (_) {}
    try { print('DB PATH (se disponibile): ${(db as dynamic).path}'); } catch (_) {}

    // 2) Schema reale della tabella
    final createSql = await db.rawQuery("SELECT sql FROM sqlite_master WHERE name='records'");
    final pragma = await db.rawQuery("PRAGMA table_info(records)");
    print('CREATE SQL: $createSql');
    print('PRAGMA: $pragma');

    // 3) Cosa stai provando a inserire davvero?
    final map = record.toMap();
    print('INSERT MAP (raw): $map');

    // (opzionale) Sanitize: rimuove chiavi con null (solo per test)
    final sanitized = <String, dynamic>{};
    map.forEach((k, v) { if (v != null) sanitized[k] = v; });
    print('INSERT MAP (sanitized): $sanitized');

    // 4) Prova insert con try/catch per vedere l’errore vero
    try {
      final id = await db.insert('records', sanitized, // prova con sanitized
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      print('NEW ID: $id');

      // 5) Leggi subito ciò che hai inserito
      final row = await db.query('records', orderBy: 'id DESC', limit: 1);
      print('LAST ROW: $row');

      return record..id = id;
    } catch (e, st) {
      print('INSERT ERROR: $e');
      print('STACK: $st');
      rethrow;
    }
  }

  // Recupera tutti i record ordinati per data (più recente prima)
  Future<List<RecordData>> getAllRecords() async {
    final db = await _dbService.database;
    final maps = await db.query(
      'records',
      orderBy: 'date DESC',
    );

    return maps.map((map) => RecordData.fromMap(map)).toList();
  }

  // Aggiorna record esistente
  Future<int> updateRecord(RecordData record) async {
    final db = await _dbService.database;
    if (record.id == null) return 0; // evita update di record senza id

    return db.update(
      'records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  // Elimina record
  Future<int> deleteRecord(int id) async {
    final db = await _dbService.database;
    return db.delete(
      'records',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Recupera record filtrati per esercizio (solo prestazionali)
  Future<List<RecordData>> getRecordsByExercise(String exercise) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'records',
      where: 'exercise = ?',
      whereArgs: [exercise],
      orderBy: 'date DESC',
    );

    return maps.map((map) => RecordData.fromMap(map)).toList();
  }

  // Recupera record biometrici (dove exercise è NULL)
  Future<List<RecordData>> getBiometricRecords() async {
    final db = await _dbService.database;
    final maps = await db.query(
      'records',
      where: 'exercise IS NULL OR exercise = ""',
      orderBy: 'date DESC',
    );

    return maps.map((map) => RecordData.fromMap(map)).toList();
  }

  // -------------------
  // Nuovi metodi per il nuovo provider
  // -------------------

  // Carica tutti i record (per RecordsProvider.loadRecords)
  Future<List<RecordData>> loadRecords() async {
    return getAllRecords();
  }

  // Salva tutti i record (per RecordsProvider.add/update/delete con lista completa)
  Future<void> saveRecords(List<RecordData> records) async {
    final db = await _dbService.database;

    // Opzione semplice: elimina tutti i record e reinserisci la lista
    await db.transaction((txn) async {
      await txn.delete('records');
      for (var r in records) {
        await txn.insert(
          'records',
          r.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}