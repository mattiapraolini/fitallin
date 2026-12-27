import '../util/met.dart';
import 'daily_summary.dart';

class WorkoutDayStats {
  final DateTime day;
  final Duration duration;
  final int steps;
  final double distanceKm;
  final int caloriesKcal;
  final DailySummary summary;
  final DailyMet met;

  const WorkoutDayStats({
    required this.day,
    required this.duration,
    required this.steps,
    required this.distanceKm,
    required this.caloriesKcal,
    required this.summary,
    required this.met,
  });
}