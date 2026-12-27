import 'package:fl_fitallin/models/routine_day.dart';
import 'package:fl_fitallin/models/workout_routine.dart';

class FullWorkoutRoutine {
  final WorkoutRoutine workoutRoutine;
  final List<RoutineDay> days;

  const FullWorkoutRoutine({
    required this.workoutRoutine,
    required this.days,
  });
}
