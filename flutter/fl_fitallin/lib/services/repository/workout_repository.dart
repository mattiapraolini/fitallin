import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import '../../models/full_workout_routine.dart';
import '../../models/routine_day.dart';
import '../../models/routine_day_with_exercises.dart';
import '../../models/workout_routine.dart';
import '../../models/exercise.dart';
import '../db_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WorkoutRepository {
  WorkoutRepository({DBService? dbService})
      : _dbService = dbService ?? DBService.instance;

  final DBService _dbService;

  static const _routinesT = 'workout_routines';
  static const _routineDaysT = 'routine_days';
  static const _routineDayExercisesT = 'routine_day_exercises';
  static const _kFavSinceKey = 'fav_since_iso';
  static const _kFavDaysKey = 'fav_days'; // Monday=0..Sunday=6
  static const _plannedExtraT = 'planned_extra_exercises';
  static const _calendarPlansT = 'calendar_day_plans';
  static const _calendarSkipsT = 'calendar_day_skips';

  // --------------------------- Letture -------------------------------------

  Future<List<WorkoutRoutine>> getAll() async {
    final db = await _dbService.database;
    final rows = await db.query(
      _routinesT,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map((r) => WorkoutRoutine.fromRow(r)).toList();
  }

  Future<List<WorkoutRoutine>> loadCustomRoutines() async {
    final db = await _dbService.database;
    final rows = await db.query(
      _routinesT,
      where: 'isCustom = 1',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map((r) => WorkoutRoutine.fromRow(r)).toList();
  }

  Future<FullWorkoutRoutine?> getFull(int routineId) async {
    final db = await _dbService.database;

    final planRows = await db.query(
      _routinesT,
      where: 'id = ?',
      whereArgs: [routineId],
      limit: 1,
    );
    if (planRows.isEmpty) return null;
    final plan = WorkoutRoutine.fromRow(planRows.first);

    final dayRows = await db.query(
      _routineDaysT,
      where: 'routineId = ?',
      whereArgs: [routineId],
      orderBy: 'dayIndex ASC',
    );

    final List<RoutineDay> days = [];
    for (final dayRow in dayRows) {
      final day = RoutineDay.fromRowDay(dayRow);

      final exerciseRows = await db.query(
        _routineDayExercisesT,
        where: 'dayId = ?',
        whereArgs: [day.id],
        orderBy: 'sortOrder ASC',
      );

      final exs = exerciseRows
          .map((e) => RoutineDayWithExercises.fromRowDayWithExercises(e))
          .toList();

      days.add(day.copyWith(exercises: exs));
    }

    return FullWorkoutRoutine(workoutRoutine: plan, days: days);
  }

  // --------------------------- CRUD Utente -------------------------------------

  Future<int> insertRoutine({
    required WorkoutRoutine workoutRoutine,
    required List<RoutineDay> days,
  }) async {
    final db = await _dbService.database;
    return await db.transaction<int>((txn) async {
      final routineId =
      await txn.insert(_routinesT, workoutRoutine.toRow()..remove('id'));

      for (final day in days) {
        final dayId = await txn.insert(_routineDaysT, {
          'routineId': routineId,
          'dayIndex': day.dayIndex,
          'title': day.title,
        });

        for (final exercise in day.exercises) {
          await txn.insert(_routineDayExercisesT, {
            'dayId': dayId,
            'exerciseId': exercise.exerciseId,
            'sets': exercise.sets,
            'reps': exercise.reps,
            'sortOrder': exercise.sortOrder,
            'muscleGroup': exercise.muscleGroup,
          });
        }
      }
      return routineId;
    });
  }

  Future<void> updateRoutine({
    required WorkoutRoutine workoutRoutine,
    required List<RoutineDay> days,
  }) async {
    if (workoutRoutine.id == null) {
      throw ArgumentError('updateRoutine richiede un WorkoutRoutine con id != null');
    }

    final db = await _dbService.database;
    await db.transaction((txn) async {
      await txn.update(
        _routinesT,
        workoutRoutine.toRow(),
        where: 'id = ?',
        whereArgs: [workoutRoutine.id],
      );

      final oldDayRows = await txn.query(
        _routineDaysT,
        where: 'routineId = ?',
        whereArgs: [workoutRoutine.id],
      );

      final oldDayIds = oldDayRows.map((r) => r['id'] as int).toList();
      if (oldDayIds.isNotEmpty) {
        await txn.delete(
          _routineDayExercisesT,
          where: 'dayId IN (${List.filled(oldDayIds.length, '?').join(',')})',
          whereArgs: oldDayIds,
        );
        await txn.delete(
          _routineDaysT,
          where: 'routineId = ?',
          whereArgs: [workoutRoutine.id],
        );
      }

      for (final day in days) {
        final dayId = await txn.insert(_routineDaysT, {
          'routineId': workoutRoutine.id,
          'dayIndex': day.dayIndex,
          'title': day.title,
        });

        for (final exercise in day.exercises) {
          await txn.insert(_routineDayExercisesT, {
            'dayId': dayId,
            'exerciseId': exercise.exerciseId,
            'sets': exercise.sets,
            'reps': exercise.reps,
            'sortOrder': exercise.sortOrder,
            'muscleGroup': exercise.muscleGroup,
          });
        }
      }
    });
  }

  Future<void> deleteRoutine(int routineId) async {
    final db = await _dbService.database;
    await db.transaction((txn) async {
      final dayRows = await txn.query(
        _routineDaysT,
        where: 'routineId = ?',
        whereArgs: [routineId],
      );
      final dayIds = dayRows.map((r) => r['id'] as int).toList();

      if (dayIds.isNotEmpty) {
        await txn.delete(
          _routineDayExercisesT,
          where: 'dayId IN (${List.filled(dayIds.length, '?').join(',')})',
          whereArgs: dayIds,
        );
        await txn.delete(
          _routineDaysT,
          where: 'routineId = ?',
          whereArgs: [routineId],
        );
      }

      await txn.delete(
        _routinesT,
        where: 'id = ?',
        whereArgs: [routineId],
      );
    });
  }

  // --------------------------- Preferiti -------------------------------------

  Future<DateTime?> getFavouriteSince() async {
    final prefs = await SharedPreferences.getInstance();
    final sinceIso = prefs.getString(_kFavSinceKey);
    return sinceIso == null ? null : DateTime.tryParse(sinceIso);
  }

  Future<List<int>?> getFavouriteDays() async {
    final prefs = await SharedPreferences.getInstance();
    final days = prefs.getStringList(_kFavDaysKey);
    return days?.map(int.parse).toList();
  }

  /// Imposta/rimuove la routine preferita.
  /// - Se [days] è valorizzato (non-custom): salvo i giorni scelti (Monday=0..Sunday=6).
  /// - Se [days] è nullo o vuoto (custom): rimuovo la preferenza dei giorni; useremo quelli della routine.
  Future<void> setFavouriteRoutine(int? routineId, {List<int>? days}) async {
    final db = await _dbService.database;
    await db.transaction((txn) async {
      await txn.update(_routinesT, {'isFavourite': 0});
      if (routineId != null) {
        await txn.update(
          _routinesT,
          {'isFavourite': 1},
          where: 'id = ?',
          whereArgs: [routineId],
        );
      }
    });

    final prefs = await SharedPreferences.getInstance();
    if (routineId != null) {
      await prefs.setString(_kFavSinceKey, DateTime.now().toIso8601String());
      if (days != null && days.isNotEmpty) {
        final normalized = days.map((d) => d % 7).toList();
        await prefs.setStringList(
          _kFavDaysKey,
          normalized.map((d) => '$d').toList(),
        );
      } else {
        await prefs.remove(_kFavDaysKey);
      }
    } else {
      await prefs.remove(_kFavSinceKey);
      await prefs.remove(_kFavDaysKey);
    }
  }

  Future<int?> getFavouriteId() async {
    final db = await _dbService.database;
    final rows = await db.query(
      _routinesT,
      columns: ['id'],
      where: 'isFavourite = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['id'] as int?;
  }

  // ------------------------------- EXTRA pianificati ------------------------

  Future<void> insertPlannedExtraForDay({
    required DateTime day,
    required int exerciseId,
  }) async {
    final db = await _dbService.database;
    final dayKey = DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    await db.insert(
      _plannedExtraT,
      {
        'exercise_id': exerciseId,
        'date': dayKey,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> deletePlannedExtraForDay({
    required DateTime day,
    required int exerciseId,
  }) async {
    final db = await _dbService.database;
    final dayKey = DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    await db.delete(
      _plannedExtraT,
      where: 'exercise_id = ? AND date = ?',
      whereArgs: [exerciseId, dayKey],
    );
  }

  Future<List<Exercise>> loadPlannedExtraForDay(DateTime day) async {
    final db = await _dbService.database;
    final dayKey = DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    final rows = await db.rawQuery('''
      SELECT e.*
      FROM $_plannedExtraT p
      JOIN exercises e ON e.id = p.exercise_id
      WHERE p.date = ?
      ORDER BY p.id ASC
    ''', [dayKey]);

    return rows
        .map((r) => Exercise(
      id: r['id'] as int?,
      name: (r['name'] as String?) ?? '',
      muscleGroup: (r['muscleGroup'] as String?) ?? '',
      description: (r['description'] as String?) ?? '',
      imageUri: r['imageUri'] as String?,
      gifUri: r['gifUri'] as String?,
      recovery: r['recovery'] as int?,
      isCustom: ((r['isCustom'] as int?) ?? 0) == 1,
    ))
        .toList();
  }

  // ---------------------- Pianificazione del giorno -------------------------

  /// Giorni previsti per la routine preferita:
  /// - scheda *non-custom* → uso i giorni salvati in prefs (se presenti);
  /// - scheda *custom* o nessuna prefs → giorni dal DB (routine_days).
  Future<Set<int>> getPlannedWeekdaysForFavourite() async {
    final favId = await getFavouriteId();
    if (favId == null) return {};

    final db = await _dbService.database;
    final r = await db.query(
      _routinesT,
      columns: ['isCustom'],
      where: 'id = ?',
      whereArgs: [favId],
      limit: 1,
    );
    final isCustom = r.isNotEmpty && ((r.first['isCustom'] as int?) ?? 0) == 1;

    if (!isCustom) {
      final uiDays = await getFavouriteDays(); // Monday=0..Sunday=6 già normalizzati in setFavouriteRoutine
      if (uiDays != null && uiDays.isNotEmpty) {
        return uiDays.map((d) => d % 7).toSet();
      }
    }

    final full = await getFull(favId);
    if (full == null) return {};
    return full.days.map((d) => d.dayIndex % 7).toSet();
  }

  /// Esercizi previsti per una data.
  /// Se l’utente ha scelto giorni in prefs (non-custom), filtro per quelli;
  /// altrimenti uso i giorni della routine (custom).
  Future<List<({int exerciseId, int requiredSets})>> getPlannedForDate(
      DateTime day) async {
    final db = await _dbService.database;
    final favId = await getFavouriteId();
    if (favId == null) return const [];

    final monday0 = (day.weekday + 6) % 7;

    final favDays = await getFavouriteDays();
    if (favDays != null && favDays.isNotEmpty) {
      final allowed = favDays.map((d) => d % 7).toSet();
      if (!allowed.contains(monday0)) {
        return const [];
      }
    }

    final rows = await db.rawQuery('''
      SELECT rde.exerciseId AS exerciseId,
             rde.sets       AS requiredSets
      FROM $_routineDaysT rd
      JOIN $_routineDayExercisesT rde ON rde.dayId = rd.id
      WHERE rd.routineId = ? AND rd.dayIndex = ?
      ORDER BY rde.sortOrder ASC
    ''', [favId, monday0]);

    return rows
        .map((r) => (
    exerciseId: (r['exerciseId'] as num).toInt(),
    requiredSets: (r['requiredSets'] as num).toInt(),
    ))
        .toList();
  }

  Future<WorkoutRoutine?> getFavouriteRoutineRow() async {
    final db = await _dbService.database;
    final rows = await db.query(_routinesT, where: 'isFavourite = 1', limit: 1);
    if (rows.isEmpty) return null;
    return WorkoutRoutine.fromRow(rows.first);
  }

  // --------------------- Calendar plans/skips: CRUD ---------------------
  Future<void> upsertCalendarPlan({
    required DateTime date,
    required int routineId,
    required int dayIndex, // Monday=0..Sunday=6
    List<String>? groups,  // null = tutti i gruppi
  }) async {
    final db = await _dbService.database;
    await db.insert(
      _calendarPlansT,
      {
        'date': dayKey(date),
        'routineId': routineId,
        'dayIndex': dayIndex % 7,
        'groups': groups == null ? null : jsonEncode(groups),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeCalendarPlan(DateTime date) async {
    final db = await _dbService.database;
    await db.delete(_calendarPlansT, where: 'date = ?', whereArgs: [dayKey(date)]);
  }

  Future<Map<String, dynamic>?> getCalendarPlanFor(DateTime date) async {
    final db = await _dbService.database;
    final rows = await db.query(
      _calendarPlansT,
      where: 'date = ?',
      whereArgs: [dayKey(date)],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    final gStr = r['groups'] as String?;
    final groups = (gStr == null) ? null : List<String>.from(jsonDecode(gStr));
    return {
      'routineId': r['routineId'] as int,
      'dayIndex': (r['dayIndex'] as num).toInt(),
      'groups': groups,
    };
  }

  Future<void> addSkipFor(DateTime date, {required int routineId}) async {
    final db = await _dbService.database;
    await db.insert(
      _calendarSkipsT,
      {
        'date': dayKey(date),
        'routineId': routineId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeSkipFor(DateTime date) async {
    final db = await _dbService.database;
    await db.delete(_calendarSkipsT, where: 'date = ?', whereArgs: [dayKey(date)]);
  }

  Future<bool> isSkipped(DateTime date) async {
    final db = await _dbService.database;
    final rows = await db.query(_calendarSkipsT, where: 'date = ?', whereArgs: [dayKey(date)], limit: 1);
    return rows.isNotEmpty;
  }

  Future<Set<DateTime>> loadManualPlanDaysInRange(DateTime start, DateTime end) async {
    final db = await _dbService.database;
    final s = dayKey(start);
    final e = dayKey(end);
    final rows = await db.query(
      _calendarPlansT,
      where: 'date BETWEEN ? AND ? AND(groups IS NULL OR groups <> ?)',
      whereArgs: [s, e, '[]'],
    );
    return rows.map((r) {
      final d = DateTime.fromMillisecondsSinceEpoch((r['date'] as num).toInt());
      return DateTime(d.year, d.month, d.day);
    }).toSet();
  }

  Future<Set<DateTime>> loadSkippedDaysInRange(DateTime start, DateTime end) async {
    final db = await await _dbService.database;
    final s = dayKey(start);
    final e = dayKey(end);
    final rows = await db.query(
      _calendarSkipsT,
      where: 'date BETWEEN ? AND ?',
      whereArgs: [s, e],
    );
    return rows.map((r) {
      final d = DateTime.fromMillisecondsSinceEpoch((r['date'] as num).toInt());
      return DateTime(d.year, d.month, d.day);
    }).toSet();
  }

  // --------------------- Spostamenti ---------------------
  /// Sposta l’intero allenamento (tutti i gruppi) da un giorno ad un altro.
  /// - Aggiunge uno SKIP sul giorno originale (se era pianificato di default).
  /// - Crea/aggiorna un PLAN esplicito sul nuovo giorno.
  Future<void> moveWholeWorkout({
    required DateTime fromDay,
    required DateTime toDay,
  }) async {
    final fav = await getFavouriteRoutineRow();
    if (fav == null) return;

    final monday0 = (fromDay.weekday + 6) % 7;
    await upsertCalendarPlan(
      date: toDay,
      routineId: fav.id!,
      dayIndex: monday0,
      groups: null, // tutti i gruppi
    );
    // Salta il giorno originale
    await addSkipFor(fromDay, routineId: fav.id!);
  }

  /// Sposta SOLO alcuni gruppi muscolari da un giorno ad un altro.
  /// Non mette SKIP automatico (perché è un trasferimento parziale).
  Future<void> moveGroups({
    required DateTime fromDay,
    required DateTime toDay,
    required List<String> groups,
  }) async {
    final fav = await getFavouriteRoutineRow();
    if (fav == null) return;

    final monday0 = (fromDay.weekday + 6) % 7;
    await upsertCalendarPlan(
      date: toDay,
      routineId: fav.id!,
      dayIndex: monday0,
      groups: groups,
    );
  }

  // --------------------- Letture per RoutineScreen ---------------------
  /// Torna i weekday indice Monday=0..Sunday=6:
  /// - se l’utente ha salvato fav_days (schede non custom), usa quelli
  /// - se no (schede custom), usa i dayIndex presenti nella routine
  Future<Set<int>> plannedWeekdaysForRoutine(int routineId) async {
    final favDays = await getFavouriteDays();
    if (favDays != null && favDays.isNotEmpty) {
      return favDays.map((d) => d % 7).toSet();
    }
    final full = await getFull(routineId);
    if (full == null) return {};
    return full.days.map((d) => d.dayIndex % 7).toSet();
  }

  int dayKey(DateTime day) => DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
}