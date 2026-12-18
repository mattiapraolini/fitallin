class DailyExerciseSummary{
  final int exerciseId;
  final String name;
  final int sets;
  final int reps;
  final int execSec;
  final int restSec;
  final double? distanceKm;
  final int? steps;
  final bool isExtra;

  const DailyExerciseSummary({
    required this.exerciseId,
    required this.name,
    required this.sets,
    required this.reps,
    required this.execSec,
    required this.restSec,
    this.distanceKm,
    this.steps,
    required this.isExtra,
  });

  int get totSec => execSec + restSec;
}

class DailySummary {
  final DateTime date;
  final List<DailyExerciseSummary> exercises;
  final int totalExecSec;
  final int totalRestSec;
  final double? totalDistanceKm;
  final int? totalSteps;

  const DailySummary({
    required this.date,
    required this.exercises,
    required this.totalExecSec,
    required this.totalRestSec,
    this.totalDistanceKm,
    this.totalSteps,
  });

  int get totalSec => totalExecSec + totalRestSec;
  int get exercisesCount => exercises.where((e) => !e.isExtra).length + (exercises.any((e) => e.isExtra) ? 1 : 0);


}