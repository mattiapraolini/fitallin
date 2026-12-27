import 'package:sqflite/sqflite.dart';
import 'db_service.dart';

class DietService {
  final DBService _dbService = DBService.instance;

  // ───────────── Aggiungi alimento a pasto principale ─────────────
  Future<void> addFood(
      String dayName,
      String mealType,
      String foodName, {
        String? foodQuantity,
        String? mealTimeIso,
      }) async {
    final db = await _dbService.database;

    await db.insert(
      'diet_entries',
      {
        'dayName': dayName,
        'mealType': mealType,
        'foodName': foodName,
        'foodQuantity': foodQuantity ?? '',
        'mealTime': mealTimeIso,
        'snackName': null,
        'snackTime': null,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ───────────── Aggiungi alimento a spuntino ─────────────
  Future<void> addSnack(
      String dayName,
      String mealType,
      String foodName, {
        String? foodQuantity,
        String? snackName,
        String? snackTimeIso,
      }) async {
    final db = await _dbService.database;

    await db.insert(
      'diet_entries',
      {
        'dayName': dayName,
        'mealType': mealType,
        'foodName': foodName,
        'foodQuantity': foodQuantity ?? '',
        'mealTime': null,
        'snackName': snackName,
        'snackTime': snackTimeIso,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ───────────── Aggiorna orario di un pasto ─────────────
  Future<void> updateMealTime(String dayName, String mealType, String mealTimeIso) async {
    final db = await _dbService.database;

    await db.update(
      'diet_entries',
      {'mealTime': mealTimeIso},
      where: 'dayName = ? AND mealType = ?',
      whereArgs: [dayName, mealType],
    );
  }

  // ───────────── Rimuovi alimento ─────────────
  Future<void> removeFood(String dayName, String mealType, String foodName, {String? snackName}) async {
    final db = await _dbService.database;

    if (snackName != null) {
      await db.delete(
        'diet_entries',
        where: 'dayName = ? AND mealType = ? AND foodName = ? AND snackName = ?',
        whereArgs: [dayName, mealType, foodName, snackName],
      );
    } else {
      await db.delete(
        'diet_entries',
        where: 'dayName = ? AND mealType = ? AND foodName = ?',
        whereArgs: [dayName, mealType, foodName],
      );
    }
  }

  // ───────────── Recupera pasti principali ─────────────
  Future<Map<String, Map<String, dynamic>>> getMealsForDay(String dayName) async {
    final db = await _dbService.database;

    final result = await db.query(
      'diet_entries',
      where: 'dayName = ? AND snackName IS NULL',
      whereArgs: [dayName],
    );

    final Map<String, Map<String, dynamic>> meals = {};
    for (var row in result) {
      final mealType = row['mealType'] as String;
      meals.putIfAbsent(mealType, () => {'foods': <Map<String, String>>[], 'time': row['mealTime']});

      meals[mealType]!['time'] ??= row['mealTime'];
      (meals[mealType]!['foods'] as List<Map<String, String>>).add({
        'name': row['foodName'] as String,
        'quantity': row['foodQuantity'] as String? ?? '',
      });
    }

    return meals;
  }

  // ───────────── Recupera spuntini raggruppati ─────────────
  Future<Map<String, Map<String, dynamic>>> getGroupedSnacksForDay(String dayName) async {
    final db = await _dbService.database;

    final result = await db.query(
      'diet_entries',
      where: 'dayName = ? AND snackName IS NOT NULL',
      whereArgs: [dayName],
    );

    final Map<String, Map<String, dynamic>> grouped = {};

    for (var row in result) {
      final snackName = row['snackName'] as String?;
      final mealType = row['mealType'] as String;
      final snackKey = "$mealType|$snackName";
      grouped.putIfAbsent(snackKey, () => {'foods': <Map<String, String>>[], 'time': row['snackTime']});

      (grouped[snackKey]!['foods'] as List<Map<String, String>>).add({
        'name': row['foodName'] as String,
        'quantity': row['foodQuantity'] as String? ?? '',
      });
    }

    return grouped;
  }
}
