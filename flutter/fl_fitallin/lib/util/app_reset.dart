import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:restart_app/restart_app.dart';

class AppReset {
  // Cancella tutte le SharedPreferences
  static Future<void> clearSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Cancella il database SQLite
  static Future<void> clearDatabase({String dbName = 'app_database.db'}) async {
    try {
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, dbName);
      if (await databaseExists(path)) {
        await deleteDatabase(path);
      }
    } catch (e) {
      debugPrint("Errore cancellando database: $e");
    }
  }

  // Cancella la cache temporanea
  static Future<void> clearCache() async {
    try {
      final cacheDir = await getTemporaryDirectory();
      if (cacheDir.existsSync()) {
        cacheDir.deleteSync(recursive: true);
      }
    } catch (e) {
      debugPrint("Errore cancellando cache: $e");
    }
  }

  // Funzione completa per resettare l'app
  static Future<void> resetApp({BuildContext? context, String dbName = 'app_v1.db'}) async {
    // "Pulizia" SharedPreferences
    await clearSharedPreferences();

    // "Pulizia" database SQLite
    await clearDatabase(dbName: dbName);

    // "Pulizia" cache temporanea
    await clearCache();

    // Riavvia l'app
    Restart.restartApp(
      notificationTitle: 'Riapertura App', // opzionale su iOS(?)
      notificationBody: 'Tocca per riaprire l\'app', // opzionale su iOS(?)
    );
  }
}
