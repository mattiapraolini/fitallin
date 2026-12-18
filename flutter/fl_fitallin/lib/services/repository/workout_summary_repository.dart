import 'dart:async';
import 'package:fl_fitallin/models/daily_summary.dart';
import 'package:fl_fitallin/services/repository/workout_repository.dart';
import 'package:flutter/cupertino.dart';
import '../../models/exercise_set_log.dart';
import '../../models/extra_activity_log.dart';
import '../db_service.dart';

class WorkoutSummaryRepository {
  WorkoutSummaryRepository({DBService? dbService})
      : _dbService = dbService ?? DBService.instance;

  final DBService _dbService;

  static const _setLogsT = 'exercise_set_logs';
  static const _extraLogsT = 'extra_activity_logs';

  Future<DailySummary> loadDailySummary(DateTime day) async {
    final totals = await getDailyTotals(day);
    final breakdown = await getExerciseBreakdown(day);

    final exercises = breakdown
        .map((e) => DailyExerciseSummary(
      exerciseId: e.exerciseId,
      name: e.name,
      sets: e.sets,
      reps: e.reps,
      execSec: e.execSec,
      restSec: e.restSec,
      steps: e.steps,
      distanceKm: e.distanceKm,
      isExtra: e.steps != null || e.distanceKm != null,
    ))
        .toList();

    return DailySummary(
      date: DateTime(day.year, day.month, day.day),
      exercises: exercises,
      totalExecSec: totals.execSec,
      totalRestSec: totals.restSec,
      totalSteps: totals.steps,
      totalDistanceKm: totals.distanceKm,
    );
  }

  Future<DateTime?> findPrevDay(DateTime day) async {
    final db = await _dbService.database;
    final key = _dayKey(day);
    final rows = await db.rawQuery('''
      SELECT MAX(date) AS d FROM(
        SELECT date FROM $_setLogsT  WHERE date < ?
        UNION
        SELECT date FROM $_extraLogsT WHERE date < ?
      )
    ''', [key, key]);
    final d = rows.first['d'] as int?;
    return d == null ? null : DateTime.fromMillisecondsSinceEpoch(d);
  }

  Future<DateTime?> findNextDay(DateTime day, {bool clampToToday = true}) async {
    final db = await _dbService.database;
    final key = _dayKey(day);
    final todayKey = _dayKey(DateTime.now());
    final rows = await db.rawQuery('''
      SELECT MIN(date) AS d FROM(
        SELECT date FROM $_setLogsT
         WHERE date > ? ${clampToToday ? 'AND date <= ?' : ''}
        UNION
        SELECT date FROM $_extraLogsT
         WHERE date > ? ${clampToToday ? 'AND date <= ?' : ''}
      )
    ''', clampToToday ? [key, todayKey, key, todayKey] : [key, key]);
    final d = rows.first['d'] as int?;
    return d == null ? null : DateTime.fromMillisecondsSinceEpoch(d);
  }

  /// Durata totale dell’allenamento del giorno (serie + recuperi + extra).
  Future<Duration> getTotalTrainingDurationForDay(DateTime day) async {
    final db = await _dbService.database;
    final key = _dayKey(day);

    final sets = await db.rawQuery('''
      SELECT COALESCE(SUM(execSeconds),0) AS exs,
             COALESCE(SUM(restSeconds),0) AS rs
      FROM $_setLogsT
      WHERE date = ?
    ''', [key]);

    final extra = await db.rawQuery('''
      SELECT COALESCE(SUM(durationSeconds),0) AS ds,
             COALESCE(SUM(restSeconds),0)     AS rs
      FROM $_extraLogsT
      WHERE date = ?
    ''', [key]);

    final sEx = (sets.first['exs'] as num).toInt();
    final sRs = (sets.first['rs'] as num).toInt();
    final eDs = (extra.first['ds'] as num).toInt();
    final eRs = (extra.first['rs'] as num).toInt();

    return Duration(seconds: sEx + sRs + eDs + eRs);
  }

  // Totali giornalieri (header sheet).
  Future<({
  int execSec,
  int restSec,
  int exercisesCount,
  int steps,
  double distanceKm
  })> getDailyTotals(DateTime day) async {
    final db = await _dbService.database;
    final key = _dayKey(day);

    final sets = await db.rawQuery('''
      SELECT COALESCE(SUM(execSeconds),0) AS exs,
             COALESCE(SUM(restSeconds),0) AS rs,
             COUNT(DISTINCT exerciseId)    AS cnt
      FROM $_setLogsT WHERE date = ?
    ''', [key]);

    final extra = await db.rawQuery('''
      SELECT COALESCE(SUM(durationSeconds),0) AS exs,
             COALESCE(SUM(restSeconds),0)     AS rs,
             COALESCE(SUM(steps),0)           AS steps,
             COALESCE(SUM(distanceKm),0)      AS km
      FROM $_extraLogsT WHERE date = ?
    ''', [key]);

    final s = sets.first, e = extra.first;
    return (
    execSec: (s['exs'] as num).toInt() + (e['exs'] as num).toInt(),
    restSec: (s['rs'] as num).toInt() + (e['rs'] as num).toInt(),
    exercisesCount: (s['cnt'] as num).toInt() +
        (((e['exs'] as num).toInt() > 0) ? 1 : 0),
    steps: (e['steps'] as num).toInt(),
    distanceKm: (e['km'] as num).toDouble(),
    );
  }

  // Breakdown per esercizio (normali + extra).
  Future<List<({
  int exerciseId,
  String name,
  int sets,
  int reps,
  int execSec,
  int restSec,
  int? steps,
  double? distanceKm
  })>> getExerciseBreakdown(DateTime day) async {
    final db = await _dbService.database;
    final key = _dayKey(day);

    // Esercizi "normali"
    final w1 = await db.rawQuery('''
      SELECT e.id   AS exerciseId,
             e.name AS name,
             COUNT(s.id)                   AS sets,
             MAX(s.reps)                   AS reps,
             COALESCE(SUM(s.execSeconds),0) AS execSec,
             COALESCE(SUM(s.restSeconds),0) AS restSec
      FROM $_setLogsT s
      JOIN exercises e ON e.id = s.exerciseId
      WHERE s.date = ?
      GROUP BY e.id, e.name
      ORDER BY name COLLATE NOCASE ASC
    ''', [key]);

    // EXTRA (uno o più log per esercizio → sommo)
    final w2 = await db.rawQuery('''
      SELECT e.id   AS exerciseId,
             e.name AS name,
             1 AS sets,
             COALESCE(SUM(l.durationSeconds),0) AS execSec,
             COALESCE(SUM(l.restSeconds),0)     AS restSec,
             COALESCE(SUM(l.steps),0)           AS steps,
             COALESCE(SUM(l.distanceKm),0)      AS distanceKm
      FROM $_extraLogsT l
      JOIN exercises e ON e.id = l.exerciseId
      WHERE l.date = ?
      GROUP BY e.id, e.name
      ORDER BY name COLLATE NOCASE ASC
    ''', [key]);

    return [
      ...w1.map((r) => (
      exerciseId: r['exerciseId'] as int,
      name: (r['name'] as String?) ?? '',
      sets: (r['sets'] as num).toInt(),
      reps: (r['reps'] as num).toInt(),
      execSec: (r['execSec'] as num).toInt(),
      restSec: (r['restSec'] as num).toInt(),
      steps: null,
      distanceKm: null,
      )),
      ...w2.map((r) => (
      exerciseId: r['exerciseId'] as int,
      name: (r['name'] as String?) ?? '',
      sets: 1,
      reps: 0,
      execSec: (r['execSec'] as num).toInt(),
      restSec: (r['restSec'] as num).toInt(),
      steps: (r['steps'] as num?)?.toInt(),
      distanceKm: (r['distanceKm'] as num?)?.toDouble(),
      )),
    ];
  }

  // Espongo i log grezzi se servono nella UI.
  Future<List<ExerciseSetLog>> loadSetLogsFor({
    required DateTime day,
    int? exerciseId,
  }) async {
    final db = await _dbService.database;
    final key = _dayKey(day);

    final rows = await db.query(
      _setLogsT,
      where: exerciseId == null ? 'date = ?' : 'date = ? AND exerciseId = ?',
      whereArgs: exerciseId == null ? [key] : [key, exerciseId],
      orderBy: 'setIndex ASC, id ASC',
    );
    return rows.map((m) => ExerciseSetLog.fromMap(m)).toList();
  }

  Future<List<ExtraActivityLog>> loadExtraLogsFor({
    required DateTime day,
    int? exerciseId,
  }) async {
    final db = await _dbService.database;
    final key = _dayKey(day);

    final rows = await db.query(
      _extraLogsT,
      where: exerciseId == null ? 'date = ?' : 'date = ? AND exerciseId = ?',
      whereArgs: exerciseId == null ? [key] : [key, exerciseId],
      orderBy: 'createdAt IS NULL, createdAt ASC, id ASC',
    );
    return rows.map((m) => ExtraActivityLog.fromMap(m)).toList();
  }

  int _dayKey(DateTime d) =>
      DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;

  Future<Map<int, int>> getDone(DateTime day) async {
    final db = await _dbService.database;
    final key = _dayKey(day);
    final rows = await db.rawQuery('''
      SELECT exerciseId, COUNT(id) AS doneSets
      FROM $_setLogsT
      WHERE date = ?
      GROUP BY exerciseId
    ''', [key]);

    final map = <int, int>{};
    for (final row in rows) {
      map[(row['exerciseId'] as num).toInt()] =
          (row['doneSets'] as num).toInt();
    }

    return map;
  }

  /// 🔹 Nuovo: esiste almeno un esercizio “normale” (no extra) in quel giorno?
  Future<bool> hasNonExtraLogs(DateTime day) async {
    final db = await _dbService.database;
    final key = _dayKey(day);
    final rows = await db.rawQuery('''
      SELECT COUNT(*) AS c
      FROM $_setLogsT
      WHERE date = ?
    ''', [key]);
    final c = (rows.first['c'] as num).toInt();
    return c > 0;
  }

  /// 🔹 Nuovo: giorni in [from, to] con almeno un esercizio “normale”.
  Future<Set<DateTime>> loadDaysWithNonExtraLogsInRange(
      DateTime from, DateTime to) async {
    final db = await _dbService.database;
    final fromKey =
        DateTime(from.year, from.month, from.day).millisecondsSinceEpoch;
    final toKey = DateTime(to.year, to.month, to.day)
        .millisecondsSinceEpoch; // incluso

    final rows = await db.rawQuery('''
      SELECT DISTINCT date
      FROM $_setLogsT
      WHERE date BETWEEN ? AND ?
      ORDER BY date ASC
    ''', [fromKey, toKey]);

    final set = <DateTime>{};
    for (final r in rows) {
      final d = DateTime.fromMillisecondsSinceEpoch(r['date'] as int);
      set.add(DateTime(d.year, d.month, d.day));
    }
    return set;
  }

  Future<bool> isDayCompleted(
      DateTime day, WorkoutRepository workoutRepo) async {
    final dayKeyStr =
        '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}';
    debugPrint('=== [isDayCompleted] $dayKeyStr ===');

    // 1) se il giorno è skippato, non è completato per definizione
    if (await workoutRepo.isSkipped(day)) {
      debugPrint(' -> giorno SKIPPATO, return false');
      return false;
    }

    final db = await DBService.instance.database;
    final favId = await workoutRepo.getFavouriteId();
    if (favId == null) {
      debugPrint(' -> nessuna scheda preferita, return false');
      return false;
    }

    // info sulla routine preferita
    final favRow = await workoutRepo.getFavouriteRoutineRow();
    final isCustom = favRow?.isCustom ?? true;
    final favDays = await workoutRepo.getFavouriteDays();
    List<int>? sortedFavDays;
    if (favDays != null && favDays.isNotEmpty) {
      sortedFavDays = List<int>.from(favDays)..sort();
    } else {
      sortedFavDays = null;
    }

    debugPrint(
        ' -> favId=$favId isCustom=$isCustom favDays=$sortedFavDays weekday=${(day.weekday + 6) % 7}');

    // helper per mappare weekday (0..6) -> dayIndex in routine_days
    int? _mapWeekdayToRoutineIndex(int weekday0) {
      if (!isCustom && sortedFavDays != null && sortedFavDays.isNotEmpty) {
        final idx = sortedFavDays.indexOf(weekday0);
        debugPrint(
            '    [_map] non-custom: weekday=$weekday0 -> splitIndex=$idx (favDays=$sortedFavDays)');
        return idx == -1 ? null : idx;
      }
      // custom (o non ho favDays) → uso direttamente il weekday come dayIndex
      debugPrint('    [_map] custom/nessun favDays: use weekday=$weekday0');
      return weekday0;
    }

    // 2) controlla se c'è un piano manuale (override)
    final manual = await workoutRepo.getCalendarPlanFor(day);

    List<({int exerciseId, int requiredSets})> planned = const [];

    if (manual != null) {
      debugPrint(' -> c\'è un piano MANUALE: $manual');

      final stored = (manual['dayIndex'] as int) % 7; // in upsert salvi Monday=0..6
      final weekdayIdx = _mapWeekdayToRoutineIndex(stored);
      if (weekdayIdx == null) {
        debugPrint(
            ' -> manual.dayIndex=$stored non mappabile su routineDays -> nessun esercizio');
        planned = const [];
      } else {
        final groups = manual['groups'] as List<String>?; // null => tutti

        final buffer = StringBuffer();
        final args = <Object?>[favId, weekdayIdx];

        if (groups != null && groups.isNotEmpty) {
          final placeholders = List.filled(groups.length, '?').join(',');
          buffer.write(' AND e.muscleGroup IN ($placeholders) ');
          args.addAll(groups);
        }

        final rows = await db.rawQuery('''
          SELECT rde.exerciseId AS exerciseId, rde.sets AS requiredSets
          FROM routine_days rd
          JOIN routine_day_exercises rde ON rde.dayId = rd.id
          JOIN exercises e ON e.id = rde.exerciseId
          WHERE rd.routineId = ? AND rd.dayIndex = ? ${buffer.toString()}
          ORDER BY rde.sortOrder ASC
        ''', args);

        planned = rows
            .map((r) => (
        exerciseId: (r['exerciseId'] as num).toInt(),
        requiredSets: (r['requiredSets'] as num).toInt(),
        ))
            .toList();
      }
    } else {
      // 3) nessun override: prendo il giorno della routine preferita
      debugPrint(' -> nessun piano manuale, uso routine preferita');

      final weekday0 = (day.weekday + 6) % 7;
      final routineIdx = _mapWeekdayToRoutineIndex(weekday0);
      if (routineIdx == null) {
        debugPrint(
            ' -> weekday=$weekday0 non è tra i giorni previsti -> nessun esercizio');
        planned = const [];
      } else {
        final rows = await db.rawQuery('''
          SELECT rde.exerciseId AS exerciseId, rde.sets AS requiredSets
          FROM routine_days rd
          JOIN routine_day_exercises rde ON rde.dayId = rd.id
          WHERE rd.routineId = ? AND rd.dayIndex = ?
          ORDER BY rde.sortOrder ASC
        ''', [favId, routineIdx]);

        planned = rows
            .map((r) => (
        exerciseId: (r['exerciseId'] as num).toInt(),
        requiredSets: (r['requiredSets'] as num).toInt(),
        ))
            .toList();
      }
    }

    debugPrint(' -> esercizi pianificati: '
        '${planned.map((p) => "[ex=${p.exerciseId}, sets=${p.requiredSets}]").join(", ")}');

    if (planned.isEmpty) {
      debugPrint(' -> planned VUOTO, return false');
      return false;
    }

    // 4) set effettivamente fatti quel giorno
    final done = await getDone(day);
    debugPrint(' -> set fatti: $done');

    // 5) completato se ogni esercizio pianificato ha almeno i set richiesti
    for (final p in planned) {
      final doneExercise = done[p.exerciseId] ?? 0;
      if (doneExercise < p.requiredSets) {
        debugPrint(
            ' -> esercizio ${p.exerciseId}: richiesti=${p.requiredSets}, fatti=$doneExercise -> NON completato');
        return false;
      }
    }

    debugPrint(' -> TUTTI COMPLETI per $day');
    return true;
  }

  Future<List<Map<String, dynamic>>> loadRecentDistances({int limit = 10}) async {
    final db = await _dbService.database;

    final result = await db.rawQuery('''
    SELECT 
      date,
      COALESCE(SUM(distanceKm), 0) AS totalKm
    FROM $_extraLogsT
    GROUP BY date
    ORDER BY date DESC
    LIMIT ?
  ''', [limit]);

    return result.map((row) {
      final day = DateTime.fromMillisecondsSinceEpoch(row['date'] as int);
      final km = (row['totalKm'] as num).toDouble();
      return {'date': day, 'km': km};
    }).toList();
  }

  /// Restituisce i gruppi muscolari per cui esiste
  /// almeno un set loggato in 'day' (solo esercizi normali, no extra) => non puoi spostare il gryppo in un altro giorno
  Future<Set<String>> loadLoggedGroupsForDay(DateTime day) async {
    final db = await _dbService.database;
    final key = _dayKey(day);

    final rows = await db.rawQuery('''
      SELECT DISTINCT e.muscleGroup AS g
      FROM $_setLogsT s
      JOIN exercises e ON e.id = s.exerciseId
      WHERE s.date = ?
    ''', [key]);

    final res = <String>{};
    for (final r in rows) {
      final g = (r['g'] as String?) ?? '';
      if (g.isNotEmpty) {
        res.add(g);
      }
    }
    return res;
  }
}