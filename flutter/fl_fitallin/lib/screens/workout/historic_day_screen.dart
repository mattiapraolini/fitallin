import 'package:flutter/material.dart';

import '../../models/daily_summary.dart';
import '../../models/exercise.dart';
import '../../services/exercise_repository.dart';
import '../../services/repository/workout_summary_repository.dart';
import '../../widgets/workout/exercise_tile.dart';
import '../../widgets/workout/group_header.dart';
import 'exercise_details_sheet.dart';

class HistoricDayScreen extends StatefulWidget {
  const HistoricDayScreen({
    super.key,
    required this.day,
  });

  final DateTime day;

  @override
  State<HistoricDayScreen> createState() => _HistoricDayScreenState();
}

class _HistoricDayScreenState extends State<HistoricDayScreen> {
  final _summaryRepo = WorkoutSummaryRepository();
  final _exRepo = ExerciseRepository();

  bool _loading = true;
  DailySummary? _summary;
  final Map<int, Exercise> _exerciseCache = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final summary = await _summaryRepo.loadDailySummary(widget.day);

    // carico i dettagli esercizi per avere nome, gruppo, immagini, ecc.
    final ids = summary.exercises.map((e) => e.exerciseId).toSet();
    final cache = <int, Exercise>{};
    for (final id in ids) {
      final ex = await _exRepo.getById(id);
      if (ex != null) cache[id] = ex;
    }

    if (!mounted) return;
    setState(() {
      _summary = summary;
      _exerciseCache
        ..clear()
        ..addAll(cache);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final date = widget.day;
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

    return Scaffold(
      appBar: AppBar(
        title: Text('Allenamento del $dateLabel'),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(context, dateLabel),
    );
  }

  Widget _buildBody(BuildContext context, String dateLabel) {
    final summary = _summary;
    if (summary == null || summary.exercises.isEmpty) {
      return const Center(
        child: Text(
          'Nessuna attività registrata in questo giorno',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    final nonExtra =
    summary.exercises.where((e) => !e.isExtra).toList(growable: false);
    final extra =
    summary.exercises.where((e) => e.isExtra).toList(growable: false);

    // Raggruppo gli esercizi non-extra per gruppo muscolare
    final Map<String, List<DailyExerciseSummary>> byGroup = {};
    for (final s in nonExtra) {
      final ex = _exerciseCache[s.exerciseId];
      final g = ex?.muscleGroup ?? 'Altro';
      byGroup.putIfAbsent(g, () => []).add(s);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Center(
          child: Text(
            'Storico allenamento',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(
            dateLabel,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white70,
            ),
          ),
        ),
        const SizedBox(height: 16),

        if (byGroup.isNotEmpty) ...[
          for (final entry in byGroup.entries) ...[
            GroupHeader(title: entry.key.toUpperCase()),
            ...entry.value.map((s) {
              final ex = _exerciseCache[s.exerciseId];
              final subtitle = '${s.sets} serie x ${s.reps} ripetizioni';
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: ExerciseTile(
                  exercise: ex,
                  subtitle: subtitle,
                  onTap: ex == null
                      ? null
                      : () => _openExerciseDetails(context, ex),
                ),
              );
            }),
            const SizedBox(height: 12),
          ],
        ],

        if (extra.isNotEmpty) ...[
          GroupHeader(title: 'EXTRA'),
          ...extra.map((s) {
            final ex = _exerciseCache[s.exerciseId];
            final extraInfo = <String>[];
            if (s.distanceKm != null && s.distanceKm! > 0) {
              extraInfo.add('${s.distanceKm!.toStringAsFixed(2)} km');
            }
            if (s.steps != null && s.steps! > 0) {
              extraInfo.add('${s.steps} passi');
            }
            final subtitle = extraInfo.isEmpty
                ? '${s.sets} attività'
                : extraInfo.join(' · ');

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ExerciseTile(
                exercise: ex,
                subtitle: subtitle,
                onTap: ex == null
                    ? null
                    : () => _openExerciseDetails(context, ex),
              ),
            );
          }),
        ],
      ],
    );
  }

  Future<void> _openExerciseDetails(
      BuildContext context, Exercise exercise) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => ExerciseDetailsSheet(
        exercise: exercise,
        repo: _exRepo,
        sessionRepo: null, // solo visualizzazione
      ),
    );
  }
}