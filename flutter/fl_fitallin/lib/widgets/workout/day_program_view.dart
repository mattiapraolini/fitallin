import 'package:flutter/material.dart';

import '../../models/exercise.dart';
import '../../models/routine_day.dart';
import '../../models/routine_day_with_exercises.dart';
import 'exercise_tile.dart';
import 'group_header.dart';

class DayProgramView extends StatelessWidget {
  const DayProgramView({
    super.key,
    required this.day,
    required this.dateLabel,
    required this.exerciseCache,
    required this.extraExercises,
    required this.plannedByExerciseId,
    required this.onTapExercise,
    this.includedGroups,
    this.dayTitleOverride,
  });

  final RoutineDay day;
  final String? dateLabel;
  final Map<int, Exercise> exerciseCache;
  final List<Exercise> extraExercises;

  /// Mappa globale exerciseId -> configurazione (sets, reps) nella scheda
  final Map<int, RoutineDayWithExercises> plannedByExerciseId;

  /// Se non null, filtra i gruppi visibili
  final Set<String>? includedGroups;
  final String? dayTitleOverride;

  final void Function(Exercise ex, {int? plannedSets, bool isExtra}) onTapExercise;

  @override
  Widget build(BuildContext context) {
    // --------- GRUPPI DELLA SCHEDA (routine) ----------
    final Map<String, List<RoutineDayWithExercises>> byGroup = {};
    for (final ex in day.exercises) {
      final g = ex.muscleGroup;
      if (includedGroups != null && !includedGroups!.contains(g)) continue;
      byGroup.putIfAbsent(g, () => []).add(ex);
    }

    // --------- ESERCIZI AGGIUNTI PER QUEL GIORNO (spostati + extra veri) ----------
    // Qui usiamo il VERO muscleGroup dell'esercizio.
    final Map<String, List<Exercise>> extraByGroup = {};
    for (final ex in extraExercises) {
      final g = (ex.muscleGroup.isEmpty ? 'EXTRA' : ex.muscleGroup);
      extraByGroup.putIfAbsent(g, () => []).add(ex);
    }

    final dayTitle = dayTitleOverride ?? day.title;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // Data in alto
        if (dateLabel != null) ...[
          Center(
            child: Text(
              dateLabel!,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Titolo del giorno (es. Lunedì / P / ecc.)
        if (dayTitle.isNotEmpty) ...[
          Text(
            dayTitle,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
        ],

        // --- Gruppi della scheda ---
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
                      : () => onTapExercise(
                    ex,
                    plannedSets: e.sets,
                    isExtra: false,
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],
          );
        }),

        // --- Gruppi spostati / extra veri ---
        if (extraByGroup.isNotEmpty) ...[
          ...extraByGroup.entries.map((entry) {
            final group = entry.key; // es. "SCHIENA", "BICIPITI", "EXTRA"
            final list = entry.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GroupHeader(title: group.toUpperCase()),
                ...list.map((ex) {
                  final exId = ex.id;
                  final plan = (exId == null)
                      ? null
                      : plannedByExerciseId[exId];

                  final bool isTrueExtra =
                      plan == null || group.toUpperCase() == 'EXTRA';

                  final subtitle =
                  (plan == null) ? '' : '${plan.sets} x ${plan.reps}';

                  return ExerciseTile(
                    exercise: ex,
                    subtitle: subtitle,
                    onTap: () => onTapExercise(
                      ex,
                      plannedSets: plan?.sets ?? 0,
                      isExtra: isTrueExtra,
                    ),
                  );
                }),
                const SizedBox(height: 12),
              ],
            );
          }),
        ],
      ],
    );
  }
}