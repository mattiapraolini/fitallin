// tool/generate_db.dart
//
// Genera un database SQLite "assets/db/app_v1.db" a partire da:
//   - assets/exercises.json
//   - assets/routines.json
//
// Uso: dart run tool/generate_db.dart [--fresh]
//
// --fresh  : cancella l'eventuale DB esistente prima di rigenerarlo
//
// Nota: questo è uno script CLI (non Flutter). Non usare rootBundle.

import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// Percorsi dei file di input/output relativi alla root del progetto
const kExercisesJsonPath = 'assets/json/exercises.json';
const kRoutinesJsonPath = 'assets/json/routines.json';
const kAlimentsJsonPath = 'assets/json/aliments.json';
const kWaterLevelIndicatorJsonPath = 'assets/json/water_level_indicator.json';
const kDbOutputPath = 'assets/db/app_v1.db';

void main(List<String> args) {
  final sw = Stopwatch()..start();
  final fresh = args.contains('--fresh');

  _logTitle('GENERATE DB');

  // Verifiche preliminari
  final exercisesFile = File(kExercisesJsonPath);
  final routinesFile = File(kRoutinesJsonPath);
  final alimentsFile = File(kAlimentsJsonPath);
  final waterFile = File(kWaterLevelIndicatorJsonPath);

  if (!exercisesFile.existsSync()) {
    stderr.writeln('❌ Manca ${kExercisesJsonPath}');
    exit(2);
  }
  if (!routinesFile.existsSync()) {
    stderr.writeln('❌ Manca ${kRoutinesJsonPath}');
    exit(2);
  }
  if (!alimentsFile.existsSync()) {
    stderr.writeln('❌ Manca ${kAlimentsJsonPath}');
    exit(2);
  }
  if(!waterFile.existsSync()) {
    stderr.writeln('❌ Manca ${kWaterLevelIndicatorJsonPath}');
    exit(2);
  }


  // Pulisci output se richiesto
  final outFile = File(kDbOutputPath);
  if (fresh && outFile.existsSync()) {
    outFile.deleteSync(recursive: true);
  }
  outFile.parent.createSync(recursive: true);

  // Crea DB
  final db = sqlite3.open(kDbOutputPath);
  try {
    db.execute('PRAGMA foreign_keys = ON;');
    _createSchema(db);

    // Rimuovi eventuali routine pre-caricate duplicate
    db.execute('BEGIN;');
    try {
      db.execute('DELETE FROM routine_day_exercises WHERE dayId IN (SELECT id FROM routine_days WHERE routineId IN (SELECT id FROM workout_routines WHERE isCustom = 0));');
      db.execute('DELETE FROM routine_days WHERE routineId IN (SELECT id FROM workout_routines WHERE isCustom = 0);');
      db.execute('DELETE FROM workout_routines WHERE isCustom = 0;');
      db.execute('COMMIT;');
    } catch (_) {
      db.execute('ROLLBACK;');
      rethrow;
    }

    // Import esercizi
    final exercisesList =
    json.decode(exercisesFile.readAsStringSync()) as List<dynamic>;
    final insertedEx = _insertExercises(db, exercisesList);
    stdout.writeln('✅ Esercizi inseriti: $insertedEx');

    // Mappa name->row per match routines
    final exRows = db.select(
        'SELECT id, name, muscleGroup FROM exercises ORDER BY id ASC;');
    final Map<String, Map<String, Object?>> exByName = {
      for (final r in exRows) (r['name'] as String).toLowerCase(): r
    };

    // Import routine
    final routinesList =
    json.decode(routinesFile.readAsStringSync()) as List<dynamic>;
    final stats = _insertRoutines(db, routinesList, exByName);

    _logTitle('RISULTATO');
    stdout.writeln('Schede inserite:   ${stats.routines}');
    stdout.writeln('Giorni inseriti:    ${stats.days}');
    stdout.writeln('Esercizi nei giorni ${stats.dayExercises}');
    if (stats.skippedExercises > 0) {
      stdout.writeln('⚠  Esercizi non trovati (saltati): ${stats.skippedExercises}');
    }
  } finally {
    db.dispose();
  }

  sw.stop();
  stdout.writeln('✅ Fatto in ${sw.elapsed.inMilliseconds} ms');
}

/// ---------------------------------------------------------------------------
/// SCHEMA
/// ---------------------------------------------------------------------------

void _createSchema(Database db) {
  _logTitle('CREO SCHEMA');

  // records
  db.execute('''
CREATE TABLE IF NOT EXISTS records(
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  userWeight   REAL NOT NULL DEFAULT 0,
  userHeight   REAL NOT NULL DEFAULT 0,
  liftedWeight REAL NOT NULL DEFAULT 0,
  exercise     TEXT,
  date         TEXT NOT NULL,
  waistCircumference REAL DEFAULT 0,
  neckCircumference REAL DEFAULT 0,
  hipCircumference REAL DEFAULT 0
);
''');

  db.execute('''
CREATE TABLE IF NOT EXISTS diet_entries(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  dayName TEXT NOT NULL,       -- Lunedì..Domenica
  mealType TEXT NOT NULL,      -- Colazione, Pranzo, Cena, AM, PM
  foodName TEXT NOT NULL,
  foodQuantity TEXT,
  mealTime TEXT,               -- orario per pasto o spuntino (ISO8601)
  snackName TEXT,              -- nome spuntino raggruppato, nullable
  snackTime TEXT              -- orario per spuntino (ISO8601)
);
''');

  // exercises
  db.execute('''
CREATE TABLE IF NOT EXISTS exercises (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  name         TEXT    NOT NULL,
  muscleGroup  TEXT    NOT NULL,
  description  TEXT    NOT NULL DEFAULT '',
  imageUri     TEXT,
  gifUri       TEXT,
  recovery     INTEGER,
  isCustom     INTEGER NOT NULL DEFAULT 0,
  UNIQUE(name, muscleGroup)
);
''');
  db.execute('CREATE INDEX IF NOT EXISTS idx_ex_name   ON exercises(name);');
  db.execute('CREATE INDEX IF NOT EXISTS idx_ex_muscle ON exercises(muscleGroup);');

  db.execute('''
  CREATE TABLE IF NOT EXISTS exercise_set_logs (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    exerciseId  INTEGER NOT NULL,
    date        INTEGER NOT NULL,
    setIndex    INTEGER NOT NULL,
    reps        INTEGER NOT NULL DEFAULT 0,
    execSeconds INTEGER NOT NULL,
    restSeconds INTEGER NOT NULL
    );
''');

  db.execute('''
  CREATE TABLE IF NOT EXISTS planned_extra_exercises (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    date        INTEGER NOT NULL,
    exercise_id  INTEGER NOT NULL,
    UNIQUE(date, exercise_id)
    );
''');


  db.execute('''
  CREATE TABLE IF NOT EXISTS extra_activity_logs(
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    exerciseId  INTEGER NOT NULL,
    date        INTEGER NOT NULL,
    durationSeconds INTEGER NOT NULL,
    steps       INTEGER,
    distanceKm  REAL,
    restSeconds INTEGER NOT NULL,
    createdAt   INTEGER NOT NULL DEFAULT (strftime('%s', 'now') * 1000)
    );
''');

  db.execute('''
  CREATE TABLE IF NOT EXISTS calendar_day_plans(
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    date        INTEGER NOT NULL,
    routineId   INTEGER NOT NULL,
    dayIndex    INTEGER NOT NULL,
    groups      TEXT
    );
''');

   db.execute('''
      CREATE TABLE acqua (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        data TEXT NOT NULL UNIQUE,
        quantita REAL NOT NULL
      )
    ''');


  db.execute('''
      CREATE TABLE pasto (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        descrizione TEXT NOT NULL,
        calorie INTEGER NOT NULL,
        carboidrati INTEGER NOT NULL,
        proteine INTEGER NOT NULL,
        grassi INTEGER NOT NULL,
        data TEXT NOT NULL,
        tipo TEXT NOT NULL,
        preferito INTEGER NOT NULL DEFAULT 0,
        frequenza INTEGER NOT NULL DEFAULT 0
      )
    ''');

  db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_calendar_day_plans_unique ON calendar_day_plans(date)');

  db.execute('''
  CREATE TABLE IF NOT EXISTS calendar_day_skips(
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    date        INTEGER NOT NULL,
    routineId   INTEGER NOT NULL
    );
''');

  db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_calendar_day_skips_unique ON calendar_day_skips(date)');



  // routines
  db.execute('''
CREATE TABLE IF NOT EXISTS workout_routines (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  name        TEXT NOT NULL,
  isCustom    INTEGER NOT NULL DEFAULT 0,
  isFavourite INTEGER NOT NULL DEFAULT 0
);
''');
  db.execute('CREATE UNIQUE INDEX IF NOT EXISTS uq_routines_preloaded ON workout_routines(name) WHERE isCustom = 0;');

  // days
  db.execute('''
CREATE TABLE IF NOT EXISTS routine_days (
  id        INTEGER PRIMARY KEY AUTOINCREMENT,
  routineId INTEGER NOT NULL,
  dayIndex  INTEGER NOT NULL,
  title     TEXT    NOT NULL DEFAULT '',
  FOREIGN KEY(routineId) REFERENCES workout_routines(id) ON DELETE CASCADE
);
''');
  db.execute('CREATE INDEX IF NOT EXISTS idx_day_routine ON routine_days(routineId);');
  db.execute('CREATE INDEX IF NOT EXISTS idx_day_order   ON routine_days(routineId, dayIndex);');
  db.execute('CREATE UNIQUE INDEX IF NOT EXISTS uq_day_per_idx ON routine_days(routineId, dayIndex);');

  // day exercises
  db.execute('''
CREATE TABLE IF NOT EXISTS routine_day_exercises (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  dayId       INTEGER NOT NULL,
  exerciseId  INTEGER NOT NULL,
  sets        INTEGER NOT NULL DEFAULT 0,
  reps        TEXT    NOT NULL DEFAULT '',
  sortOrder   INTEGER NOT NULL DEFAULT 0,
  muscleGroup TEXT    NOT NULL DEFAULT '',
  FOREIGN KEY(dayId)      REFERENCES routine_days(id)       ON DELETE CASCADE,
  FOREIGN KEY(exerciseId) REFERENCES exercises(id)
);
''');
  db.execute('CREATE INDEX IF NOT EXISTS idx_dayex_day   ON routine_day_exercises(dayId);');
  db.execute('CREATE INDEX IF NOT EXISTS idx_dayex_order ON routine_day_exercises(dayId, sortOrder);');
  db.execute('CREATE UNIQUE INDEX IF NOT EXISTS uq_dayex_unique ON routine_day_exercises(dayId, sortOrder, exerciseId);');

  stdout.writeln('✅ Schema creato.');
}

/// ---------------------------------------------------------------------------
/// INSERT ESERCIZI
/// ---------------------------------------------------------------------------

int _insertExercises(Database db, List list) {
  _logTitle('INSERISCO ESERCIZI');

  final stmt = db.prepare('''
INSERT OR IGNORE INTO exercises
  (name, muscleGroup, description, imageUri, gifUri, recovery, isCustom)
VALUES (?, ?, ?, ?, ?, ?, 0);
''');

  var count = 0;
  db.execute('BEGIN;');
  try {
    for (final e in list) {
      if (e is! Map) continue;
      final name = _asString(e['name'], fallback: '');
      final muscle = _asString(e['muscleGroup'], fallback: '');
      if (name.isEmpty || muscle.isEmpty) continue;

      stmt.execute([
        name,
        muscle,
        _asString(e['description'], fallback: ''),
        _asString(e['imageUri']),
        _asString(e['gifUri']),
        _asInt(e['recovery'])
      ]);
      count++;
    }
    db.execute('COMMIT;');
  } catch (err) {
    db.execute('ROLLBACK;');
    rethrow;
  } finally {
    stmt.dispose();
  }
  return count;
}

/// ---------------------------------------------------------------------------
/// INSERT ROUTINES (+ giorni + esercizi giorni)
/// ---------------------------------------------------------------------------

class _RoutineStats {
  final int routines;
  final int days;
  final int dayExercises;
  final int skippedExercises;
  const _RoutineStats(
      this.routines, this.days, this.dayExercises, this.skippedExercises);
}

_RoutineStats _insertRoutines(Database db, List routines,
    Map<String, Map<String, Object?>> exByName) {
  _logTitle('INSERISCO ROUTINES');

  var rCount = 0;
  var dCount = 0;
  var xCount = 0;
  var skipped = 0;

  db.execute('BEGIN;');
  try {
    for (final r in routines) {
      if (r is! Map) continue;
      final rName = _asString(r['name'], fallback: 'Senza nome');

      // INSERT routine
      db.execute('''
        INSERT OR IGNORE INTO workout_routines (name, isCustom, isFavourite)
        VALUES (?, 0, 0);
      ''', [rName]);

      final planRow = db.select(
          'SELECT id FROM workout_routines WHERE name = ? AND isCustom = 0 LIMIT 1;',
          [rName]);
      if (planRow.isEmpty) continue;
      final planId = planRow.first['id'] as int;
      rCount++;

      final days = (r['days'] is List) ? r['days'] as List : const [];
      for (final d in days) {
        if (d is! Map) continue;
        final dayIndex = _asInt(d['dayIndex']) ?? 0;
        final title = _asString(d['title'], fallback: 'Giorno ${dayIndex + 1}');

        db.execute('''
          INSERT OR IGNORE INTO routine_days (routineId, dayIndex, title)
          VALUES (?, ?, ?);
        ''', [planId, dayIndex, title]);

        final dayRow = db.select(
            'SELECT id FROM routine_days WHERE routineId = ? AND dayIndex = ? LIMIT 1;',
            [planId, dayIndex]);
        if (dayRow.isEmpty) continue;
        final dayId = dayRow.first['id'] as int;
        dCount++;

        final exercises =
        (d['exercises'] is List) ? d['exercises'] as List : const [];
        for (int i = 0; i < exercises.length; i++) {
          final ex = exercises[i];
          if (ex is! Map) continue;
          final name = _asString(ex['exerciseName']);
          if (name.isEmpty) continue;

          final match = exByName[name.toLowerCase()];
          if (match == null) {
            skipped++;
            stderr.writeln('⚠  Esercizio non trovato nel DB: "$name" (saltato)');
            continue;
          }

          final sets = _asInt(ex['sets']) ?? 0;
          final reps = _asString(ex['reps'], fallback: '');
          final exId = match['id'] as int;
          final muscle = _asString(match['muscleGroup'], fallback: '');

          db.execute('''
            INSERT OR IGNORE INTO routine_day_exercises
              (dayId, exerciseId, sets, reps, sortOrder, muscleGroup)
            VALUES (?, ?, ?, ?, ?, ?);
          ''', [dayId, exId, sets, reps, i, muscle]);

          xCount++;
        }
      }
    }

    db.execute('COMMIT;');
  } catch (err) {
    db.execute('ROLLBACK;');
    rethrow;
  }

  return _RoutineStats(rCount, dCount, xCount, skipped);
}

/// ---------------------------------------------------------------------------
/// Helpers
/// ---------------------------------------------------------------------------

String _asString(Object? v, {String fallback = ''}) {
  if (v == null) return fallback;
  if (v is String) return v.trim();
  return v.toString().trim();
}

int? _asInt(Object? v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('$v');
}

void _logTitle(String text) {
  stdout.writeln('\n=== $text ===');
}
