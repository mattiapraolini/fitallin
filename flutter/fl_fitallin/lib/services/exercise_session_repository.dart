import '../models/exercise_session.dart';
import 'db_service.dart';

class ExerciseSessionRepository {
  ExerciseSessionRepository({DBService? dbService})
      : _dbService = dbService ?? DBService.instance;

  final DBService _dbService;

  static const _setLogsT  = 'exercise_set_logs';
  static const _extraLogsT = 'extra_activity_logs';

  Future<void> save(ExerciseSessionResult result) async {
    final db = await _dbService.database;
    await db.transaction((txn) async {
      final dayKey = DateTime(result.date.year, result.date.month, result.date.day)
          .millisecondsSinceEpoch;

      if (!result.isExtra) {
        final sets  = result.perSetSeconds;
        final rests = result.perRestSeconds;

        // itera sul numero di serie (sets)
        for (var i = 0; i < sets.length; i++) {
          await txn.insert(_setLogsT, {
            'exerciseId':  result.exerciseId,
            'date':        dayKey,
            'setIndex':    i + 1,                    // 1..N
            'execSeconds': sets[i],
            'restSeconds': (i < rests.length) ? rests[i] : 0,
          });
        }
      } else {
        final totalRest = result.perRestSeconds.isEmpty
            ? 0
            : result.perRestSeconds.reduce((a, b) => a + b);

        await txn.insert(_extraLogsT, {
          'exerciseId':      result.exerciseId,
          'date':            dayKey,
          'durationSeconds': result.totalActiveSeconds,
          'restSeconds':     totalRest,
          'steps':           result.totalSteps,
          'distanceKm':      result.distanceKm,
          'createdAt':       DateTime.now().millisecondsSinceEpoch,
        });
      }
    });
  }

  Future<void> deleteAllLogsForDay(DateTime day) async {
    final db = await _dbService.database;
    final key = DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.delete(_setLogsT,  where: 'date = ?', whereArgs: [key]);
      await txn.delete(_extraLogsT, where: 'date = ?', whereArgs: [key]);
    });
  }

  Future<Map<String, dynamic>> getExtraDayTotals(DateTime day) async {
    final db = await _dbService.database;
    final key = DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;

    final r = await db.rawQuery('''
      SELECT 
        COALESCE(SUM(steps), 0)       AS steps,
        COALESCE(SUM(distanceKm), 0)  AS km
      FROM $_extraLogsT
      WHERE date = ?
    ''', [key]);

    final row = r.first;
    return {
      'steps': (row['steps'] as num).toInt(),
      'km':    (row['km'] as num).toDouble(),
    };
  }

  Future<bool> isExerciseCompletedOnDay({
    required int exerciseId,
    required DateTime day,
    required int expectedSets,
}) async {
    final db = await _dbService.database;
    final key = DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    final rows = await db.rawQuery('''
      SELECT COUNT(DISTINCT setIndex) AS done
      FROM $_setLogsT
      WHERE date = ? AND exerciseId = ?
    ''', [key, exerciseId]);
    final done = (rows.first['done'] as num)?.toInt() ?? 0;
    return expectedSets > 0 && done >= expectedSets;
  }
}