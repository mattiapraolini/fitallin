import 'dart:convert';
import 'dart:core';

import 'package:fl_fitallin/models/routine_day_with_exercises.dart';

class RoutineDay {
  final int? id;
  final int? routineId;
  final int dayIndex;
  final String title;
  final List<RoutineDayWithExercises> exercises;

  const RoutineDay ({
    this.id,
    this.routineId,
    required this.dayIndex,
    required this.title,
    this.exercises = const [],
  });

  // Utile per converisone e mappatura dal DB
  factory RoutineDay.fromRowDay(Map<String, Object?> r) => RoutineDay(
    id: r['id'] as int?,
    routineId: r['routineId'] as int?,
    dayIndex: r['dayIndex'] as int,
    title: (r['title'] as String?) ?? '',
  );

  // Utile per converisone da formato JSON
  factory RoutineDay.fromJson(Map<String, dynamic> json) =>
      RoutineDay(
        id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
        routineId: json['routineId'] is int? json['routineId'] : int.tryParse(json['routineId']?.toString() ?? ''),
        dayIndex: json['dayIndex'] is int ? json['dayIndex'] : int.tryParse(json['dayIndex']?.toString() ?? ''),
        title: (json['title'] as String?)?.trim() ?? '',
        exercises: (json['exercises'] as List<dynamic>? ?? [])
            .map((e) => RoutineDayWithExercises.fromJson(e)).toList()
      );

  static List<RoutineDay> listFromJson(String jsonString){
    final List<dynamic> data = json.decode(jsonString);
    return data.map((e) => RoutineDay.fromJson(e as Map<String, dynamic>)).toList();
  }

  RoutineDay copyWith({
    int? id,
    int? routineId,
    int? dayIndex,
    String? title,
    List<RoutineDayWithExercises>? exercises,
  }) =>
      RoutineDay(
        id: id ?? this.id,
        routineId: routineId ?? this.routineId,
        dayIndex: dayIndex ?? this.dayIndex,
        title: title ?? this.title,
        exercises: exercises ?? this.exercises,
      );
}