import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DBService {
  DBService._();
  static final DBService instance = DBService._();

  static const String _kDbName = 'app_v1.db';
  static const String _kAssetPath = 'assets/db/app_v1.db';

  Database? _db;

  /// Ritorna il database aperto, inizializzandolo solo se serve
  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _openOrCreateDb();
    return _db!;
  }

  /// Apertura sicura del DB: copia dagli asset solo se non esiste
  Future<Database> _openOrCreateDb() async {
    final dbDir = await getDatabasesPath();
    final dbPath = join(dbDir, _kDbName);

    final file = File(dbPath);
    final existsOnDisk = await file.exists();
    final existsInSqflite = await databaseExists(dbPath);

    // Controllo doppio per maggiore sicurezza
    if (!existsOnDisk && !existsInSqflite) {
      print('[DBService] Primo avvio: copio il DB dagli assets...');
      try {
        await Directory(dbDir).create(recursive: true);
        final data = await rootBundle.load(_kAssetPath);
        final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
        await file.writeAsBytes(bytes, flush: true);
        print('[DBService] DB copiato in $dbPath');
      } catch (e) {
        print('[DBService] Errore durante la copia: $e');
      }
    } else {
      print('[DBService] DB già presente in $dbPath');
    }

    // Apertura definitiva
    return openDatabase(
      dbPath,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onOpen: (db) => print('[DBService] DB aperto correttamente.'),
    );
  }

  /// Chiude la connessione corrente
  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
      print('[DBService] Connessione al DB chiusa.');
    }
  }

  /// Cancella il DB locale per ricopiarlo al prossimo avvio (solo manuale)
  Future<void> resetAndRecopy() async {
    final dbDir = await getDatabasesPath();
    final dbPath = join(dbDir, _kDbName);
    if (await File(dbPath).exists()) {
      print('[DBService] Reset del DB locale...');
      await close();
      await deleteDatabase(dbPath);
      print('[DBService] DB eliminato, verrà ricreato al prossimo avvio.');
    }
  }
}


