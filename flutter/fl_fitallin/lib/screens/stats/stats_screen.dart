import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/daily_summary.dart';
import '../../providers/records_provider.dart';
import '../../providers/goals_provider.dart';
import '../../providers/stats_provider.dart';
import '../../services/met_service.dart';
import '../../services/repository/workout_summary_repository.dart';
import '../../util/met.dart';
import '../../widgets/stats/body_stats.dart';
import '../../widgets/stats/goals_stats.dart';
import '../../widgets/stats/workout_stats.dart';
import '../../widgets/stats/nutrition_stats.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});


  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {

  @override
  void initState(){
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // -------------------
              // Valori corporei
              // -------------------
              const BodyStatsWidget(),
              const SizedBox(height: 16),

              // -------------------
              // Obiettivi corporei
              // -------------------
              Consumer3<GoalsProvider, RecordsProvider, StatsProvider>(
                builder: (context, goalsProvider, recordsProvider, statsProvider, _) {
                  final weightRecords = recordsProvider.validWeightRecords
                      .map((r) => WeightRecord(
                    weight: r.userWeight ?? 0.0,
                    date: r.date,
                  ))
                      .toList();

                  final latestWeight = statsProvider.latestWeight;

                  return GoalsStatsWidget(
                    allRecords: weightRecords,
                    // Passiamo il valore reale (nullable) così il widget può sapere se c'è un obiettivo impostato
                    targetWeight: goalsProvider.targetWeight,
                    goalStartDate: goalsProvider.creationDate,
                    goalTargetDate: goalsProvider.targetDate,
                    // manteniamo lo startWeight: se non fornito, fallback a latestWeight
                    startWeight: goalsProvider.startWeight ?? latestWeight,
                  );
                },
              ),
              const SizedBox(height: 16),

              // -------------------
              // Statistiche allenamento
              // -------------------

              const WorkoutStatsWidget(),
              const SizedBox(height: 16),

              // -------------------
              // Statistiche nutrizione
              // -------------------
              const NutritionStatsWidget(),
              const SizedBox(height: 16),

              // -------------------
              // Disclaimer
              // -------------------
              Padding(
                padding:
                const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4),
                child: Text(
                  'I valori presentati costituiscono un riferimento indicativo e di supporto, '
                      'sono forniti a scopo informativo e non sostituiscono visite o valutazioni mediche. '
                      'Consultare un professionista per informazioni specifiche.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade500,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}