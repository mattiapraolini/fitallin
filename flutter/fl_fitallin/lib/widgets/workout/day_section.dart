import 'package:flutter/material.dart';

import '../../models/exercise.dart';
import '../../models/routine_day.dart';
import '../../models/routine_day_with_exercises.dart';
import 'exercise_tile.dart';
import 'group_header.dart';

class DaySection extends StatelessWidget {
  const DaySection({super.key,
    required this.index,
    required this.day,
    required this.exerciseCache,
    required this.onTapExercise,
  });

  final int index;
  final RoutineDay day;
  final Map<int, Exercise> exerciseCache;

  // Callback aggiornata
  final void Function(Exercise ex, {int? plannedSets}) onTapExercise;

  @override
  Widget build(BuildContext context) {
    final Map<String, List<RoutineDayWithExercises>> byGroup = {};
    for (final ex in day.exercises) {
      byGroup.putIfAbsent(ex.muscleGroup, () => []).add(ex);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Text(
            day.title.isNotEmpty ? day.title : 'Giorno ${index + 1}',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        ...byGroup.entries.map((entry) {
          final group = entry.key;
          final list = entry.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GroupHeader(title: group.toUpperCase()),
              ...list.map((e) {
                final ex = exerciseCache[e.exerciseId];
                return ExerciseTile(
                  exercise: ex,
                  subtitle: '${e.sets} x ${e.reps}',
                  onTap: ex == null
                      ? null
                      : () => onTapExercise(ex, plannedSets: e.sets),
                );
              }),
              const SizedBox(height: 12),
            ],
          );
        })
      ],
    );
  }
}

