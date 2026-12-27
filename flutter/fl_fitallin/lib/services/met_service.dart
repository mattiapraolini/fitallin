import '../util/met.dart';
import '../models/daily_summary.dart';
import 'repository/workout_summary_repository.dart';

DailyMet computeDailyMetFromSummaryData(DailySummary s) {
  double sumMinutes = 0.0, sumMetMinutes = 0.0;
  for (final e in s.exercises) {
    final minutes = (e.execSec.clamp(0, 1 << 31) / 60.0);
    if (minutes <= 0) continue;
    final met = metForExercise(e.name);
    sumMinutes += minutes;
    sumMetMinutes += met * minutes;
  }
  final weighted = sumMinutes > 0 ? (sumMetMinutes / sumMinutes) : 0.0;
  return DailyMet(totalMetMin: sumMetMinutes, weightedMet: weighted);
}

Future<DailyMet> computeDailyMetFromSummary({
  required WorkoutSummaryRepository summaryRepo,
  required DateTime day,
}) async {
  final s = await summaryRepo.loadDailySummary(
    DateTime(day.year, day.month, day.day),
  );
  return computeDailyMetFromSummaryData(s);
}