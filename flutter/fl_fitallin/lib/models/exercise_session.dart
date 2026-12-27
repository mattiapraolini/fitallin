class ExerciseSessionConfig {
  const ExerciseSessionConfig({
    required this.date,
    this.sets,
    this.restSec,
    this.isExtra = false,
  });

  final DateTime date;
  final int? sets;
  final int? restSec;
  final bool isExtra;
}

class ExerciseSessionResult {
  ExerciseSessionResult({
    required this.exerciseId,
    required this.date,
    required this.totalActiveSeconds,
    required this.perSetSeconds,
    required this.perRestSeconds,
    required this.isExtra,
    this.totalSteps = 0,
    this.distanceKm = 0.0,
  });

  final int exerciseId;
  final DateTime date;
  final int totalActiveSeconds;
  final List<int> perSetSeconds;
  final List<int> perRestSeconds;
  final bool isExtra;
  final int totalSteps;
  final double distanceKm;


  // Utile per converisone e mappatura verso il DB
  Map<String, dynamic> toRow() => {
    'exerciseId': exerciseId,
    'date': date.toIso8601String(),
    'totalActiveSeconds': totalActiveSeconds,
    'perSetSeconds': perSetSeconds.join(','),
    'perRestSeconds': perRestSeconds.join(','),
    'isExtra': isExtra ? 1 : 0,
    'totalSteps': totalSteps,
    'distanceKm': distanceKm,
  };

  // Utile per converisone e mappatura dal DB
  factory ExerciseSessionResult.fromRow(Map<String, dynamic> row) {
    return ExerciseSessionResult(
      exerciseId: row['exerciseId'] as int,
      date: DateTime.parse(row['date'] as String),
      totalActiveSeconds: row['totalActiveSeconds'] as int,
      perSetSeconds: (row['perSetSeconds'] as String)
          .split(',')
          .where((e) => e.isNotEmpty)
          .map(int.parse)
          .toList(),
      perRestSeconds: (row['perRestSeconds'] as String)
          .split(',')
          .where((e) => e.isNotEmpty)
          .map(int.parse)
          .toList(),
      isExtra: (row['isExtra'] as int) == 1,
      totalSteps: row['totalSteps'] as int,
      distanceKm: row['distanceKm'] as double,

    );
  }
}


