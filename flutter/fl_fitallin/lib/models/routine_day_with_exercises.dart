import 'dart:convert';

class RoutineDayWithExercises {
  final int? id;
  final int? dayId;
  final int exerciseId;
  final int sets;
  final String reps;
  final int sortOrder;
  final String muscleGroup;

  const RoutineDayWithExercises({
    this.id,
    this.dayId,
    required this.exerciseId,
    required this.sets,
    required this.reps,
    required this.sortOrder,
    required this.muscleGroup,
  });

  // Utile per converisone e mappatura dal DB
  factory RoutineDayWithExercises.fromRowDayWithExercises(Map<String, Object?> r) => RoutineDayWithExercises(
    id: r['id'] as int?,
    dayId: r['dayId'] as int?,
    exerciseId: (r['exerciseId'] as int?) ?? 0,
    sets: (r['sets'] as int?) ?? 0,
    reps: (r['reps'] as String?) ?? '',
    sortOrder: (r['sortOrder'] as int?) ?? 0,
    muscleGroup: (r['muscleGroup'] as String?) ?? '',
  );

  // Utile per converisone da formato JSON
  factory RoutineDayWithExercises.fromJson(Map<String, dynamic> json) =>
      RoutineDayWithExercises(
        sortOrder: json['sortOrder'] ?? 0,
        exerciseId: json['exerciseId'] ?? 0,
        sets: json['sets'] ?? 0,
        reps: json['reps'] ?? 0,
        muscleGroup: (json['muscleGroup'] as String?) ?? '',
      );

  static List<RoutineDayWithExercises> listFromJson(String jsonString){
    final List<dynamic> data = json.decode(jsonString);
    return data.map((e) => RoutineDayWithExercises.fromJson(e as Map<String, dynamic>)).toList();
  }

  RoutineDayWithExercises copyWith({
    int? id,
    int? dayId,
    int? exerciseId,
    int? sets,
    String? reps,
    int? sortOrder,
    String? muscleGroup,
  }) => RoutineDayWithExercises(
    id: id ?? this.id,
    dayId: dayId ?? this.dayId,
    exerciseId: exerciseId ?? this.exerciseId,
    sets: sets ?? this.sets,
    reps: reps ?? this.reps,
    sortOrder: sortOrder ?? this.sortOrder,
    muscleGroup: muscleGroup ?? this.muscleGroup,
  );
}

