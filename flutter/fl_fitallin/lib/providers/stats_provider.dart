import 'dart:math';
import 'package:flutter/foundation.dart';

import '../services/repository/pasto_repository.dart';
import 'profile_provider.dart';
import 'records_provider.dart';

import '../services/repository/workout_summary_repository.dart';
import '../services/met_service.dart';
import '../models/workout_day_stats.dart';
import '../models/record_data.dart';

class StatsProvider extends ChangeNotifier {
  StatsProvider({WorkoutSummaryRepository? summaryRepo})
      : _repo = summaryRepo ?? WorkoutSummaryRepository();

  ProfileProvider? _profile;
  RecordsProvider? _records;
  final WorkoutSummaryRepository _repo;

  // Cache leggere
  List<Map<String, dynamic>> _recentDistances = const [];
  List<Map<String, dynamic>> _recentDurations = const [];
  List<Map<String, dynamic>> _recentCalories = const [];
  Map<String, List<Map<String, dynamic>>> _performanceSeries = const {};
  bool _computedSeries = false;

  // Cache per stats giornaliere
  final Map<DateTime, WorkoutDayStats> _dayStatsCache = {};
  double todayReachedCalories = 0.0;

  // Listener dei provider dipendenti
  VoidCallback? _profileListener;
  VoidCallback? _recordsListener;

  // Collega i providers e registra i listener
  void bind({
    required ProfileProvider profile,
    required RecordsProvider records,
  }) {
    final profileChanged = _profile != profile;
    final recordsChanged = _records != records;

    if (profileChanged) {
      _profile?.removeListener(_onDepsChanged);
      _profile = profile;
      _profileListener ??= _onDepsChanged;
      _profile!.addListener(_onDepsChanged);
    }
    if (recordsChanged) {
      _records?.removeListener(_onRecordsChanged);
      _records = records;
      _recordsListener ??= _onRecordsChanged;
      _records!.addListener(_onRecordsChanged);
    }

    // Invalida cache derivate quando cambiano i riferimenti
    _invalidateAll();
    notifyListeners();
  }

  void _onDepsChanged() {
    // Profilo cambiato -> invalida e notifica
    _invalidateAll();
    notifyListeners();
  }

  void _onRecordsChanged() {
    // Records cambiati -> invalida e notifica
    _invalidateAll();
    notifyListeners();
  }

  void _invalidateAll() {
    _computedSeries = false;
    _dayStatsCache.clear();
    _recentDistances = const [];
    _recentDurations = const [];
    _recentCalories = const [];
  }

  @override
  void dispose() {
    _profile?.removeListener(_onDepsChanged);
    _records?.removeListener(_onRecordsChanged);
    super.dispose();
  }

  // Stato pronto: profilo inizializzato + i record non sono in caricamento
  bool get ready {
    final pReady = _profile?.isInitialized == true;
    final rLoaded = _records?.isLoading == false;
    return pReady && rLoaded;
  }

  ProfileProvider get profile => _profile!;
  RecordsProvider get records => _records!;

  // Helpers "ultimo biometrico"
  RecordData? get _latestBiometric {
    final list = records.biometricRecords;
    if (list.isEmpty) return null;
    list.sort((a, b) => b.date.compareTo(a.date)); // DESC
    return list.first;
  }

  double get latestWeight {
    final w = _latestBiometric?.userWeight ?? 0.0;
    return (w.isFinite && w > 0) ? w.toDouble() : 0.0;
  }

  double get latestHeight {
    final h = _latestBiometric?.userHeight ?? 0.0;
    return (h.isFinite && h > 0) ? h.toDouble() : 0.0;
  }

  String get gender => _profile?.gender ?? '';
  int get age => _profile?.age ?? 0;

  double get lifestyleFactor {
    // se già calcolato nel ProfileProvider, puoi leggere direttamente da lì
    switch (_profile?.userData.lifestyle.toLowerCase()) {
      case 'sedentario':
        return 1.2;
      case 'leggermente attivo':
        return 1.375;
      case 'molto attivo':
        return 1.725;
      case 'estremamente attivo':
        return 1.9;
      default:
        return 1.55; // 'moderatamente attivo'
    }
  }

  // CALCOLI CORPOREI

  double calculateBMI({required double weight, required double height}) {
    if (weight <= 0 || height <= 0) return 0.0;
    final h = height / 100.0;
    return weight / pow(h, 2);
  }

  double get bmi => calculateBMI(weight: latestWeight, height: latestHeight);

  String bmiCategory(double v) {
    if (v < 18.5) return 'Sottopeso';
    if (v < 25.0) return 'Normale';
    if (v < 30.0) return 'Sovrappeso';
    return 'Obeso';
  }

  String get bmiCategoryNow => bmiCategory(bmi);

  double _leanMassBoer({
    required double weight,
    required double height,
    required String gender,
  }) {
    if (gender.toLowerCase().startsWith('m')) {
      return (0.407 * weight + 0.267 * height - 19.2).clamp(0.0, weight);
    } else {
      return (0.252 * weight + 0.473 * height - 48.3).clamp(0.0, weight);
    }
  }

  double _bodyFatUSNavy({
    required String gender,
    required double height,
    required double neck,
    required double waist,
    double? hips,
  }) {
    if (height <= 0 || neck <= 0 || waist <= 0) return 0.0;
    if (gender.toLowerCase().startsWith('m')) {
      return (495 /
          (1.0324 -
              0.19077 * (log(waist - neck) / ln10) +
              0.15456 * (log(height) / ln10)) -
          450)
          .clamp(0.0, 60.0);
    } else {
      if (hips == null || hips <= 0) return 0.0;
      return (495 /
          (1.29579 -
              0.35004 * (log(waist + hips - neck) / ln10) +
              0.22100 * (log(height) / ln10)) -
          450)
          .clamp(0.0, 60.0);
    }
  }

  Map<String, double> get bodyComposition {
    final weight = latestWeight;
    final height = latestHeight;
    if (weight <= 0 || height <= 0) {
      return {
        'bmi': 0.0,
        'leanMass': 0.0,
        'fatMass': 0.0,
        'leanPercent': 0.0,
        'fatPercent': 0.0,
      };
    }

    final waist = _latestBiometric?.waistCircumference ?? 0.0;
    final neck = _latestBiometric?.neckCircumference ?? 0.0;
    final hips = _latestBiometric?.hipCircumference ?? 0.0;

    final bmiNow = calculateBMI(weight: weight, height: height);

    double leanMass, fatMass, fatPercent;
    if (waist > 0 && neck > 0 && gender.isNotEmpty) {
      final bf = _bodyFatUSNavy(
        gender: gender,
        height: height,
        neck: neck,
        waist: waist,
        hips: hips,
      );
      fatPercent = (bf / 100.0).clamp(0.0, 1.0);
      fatMass = weight * fatPercent;
      leanMass = (weight - fatMass).clamp(0.0, weight);
    } else {
      leanMass = _leanMassBoer(weight: weight, height: height, gender: gender);
      fatMass = (weight - leanMass).clamp(0.0, weight);
      fatPercent = (fatMass / weight).clamp(0.0, 1.0);
    }

    final leanPercent = (leanMass / weight).clamp(0.0, 1.0);

    return {
      'bmi': bmiNow,
      'leanMass': leanMass,
      'fatMass': fatMass,
      'leanPercent': leanPercent,
      'fatPercent': fatPercent,
    };
  }

  double calculateBMR({required double weight, required double height}) {
    final a = age.toDouble();
    if (weight <= 0 || height <= 0) return 0.0;
    if (gender.toLowerCase() == 'maschio' || gender.toLowerCase() == 'male') {
      return (10 * weight + 6.25 * height - 5 * a + 5);
    } else {
      return (10 * weight + 6.25 * height - 5 * a - 161);
    }
  }

  double get bmr => calculateBMR(weight: latestWeight, height: latestHeight);

  Future<void> loadTodayReached() async {
    final today = DateTime.now();
    final date = "${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}";

    final pastoRepo = PastoRepository();
    final kcalReached = await pastoRepo.getKcalTotaliByData(date);

    todayReachedCalories = kcalReached.toDouble();
    notifyListeners();
  }

  // Restituisce il valore calcolato per il TDEE odierno:
  // (2 modalità di calcolo in base ai dati a disposizione)
  // - ci sono calorie bruciate oggi -> BMR + calorie bruciate(burned)
  // - altrimenti -> BMR * fattore di stile di vita(lifestyleFactor)
  double get todayTdee {
    final burned = todayStats?.caloriesKcal.toDouble() ?? 0.0;
    if (burned > 0) {
      return bmr + burned;
    } else {
      return bmr * lifestyleFactor;
    }
  }

  // WORKOUT (distanze, durate e kcal bruciate)
  // Calcola le stats di allenamento per la giornata
  Future<WorkoutDayStats> loadWorkoutStats(DateTime day, {bool force = false}) async {
    final key = DateTime(day.year, day.month, day.day);

    if(!force) {
      final cached = _dayStatsCache[key];
      if (cached != null) return cached;
    }

    // Riassunto esercizi (serie/extra) e MET
    final summary = await _repo.loadDailySummary(day);
    final met = await computeDailyMetFromSummary(summaryRepo: _repo, day: day);

    // Durata complessiva (serie + recuperi + extra)
    final duration = await _repo.getTotalTrainingDurationForDay(day);

    // Passi/distanza dai totali del giorno
    final steps = summary.totalSteps ?? 0;
    final distanceKm = summary.totalDistanceKm ?? 0.0;

    // Calorie = peso * MET_pesato * ore
    final weight = latestWeight;
    final hours = duration.inSeconds / 3600.0;
    final kcal = (weight > 0) ? (weight * met.weightedMet * hours).round() : 0;

    final stats = WorkoutDayStats(
      day: key,
      duration: duration,
      steps: steps,
      distanceKm: distanceKm,
      caloriesKcal: kcal,
      summary: summary,
      met: met,
    );

    _dayStatsCache[key] = stats;
    notifyListeners();
    return stats;
  }

  // Helper per “oggi” (async)
  Future<WorkoutDayStats> loadTodayStats({bool force = false}) async {
    final stats = await loadWorkoutStats(DateTime.now(), force: force);
    await loadTodayReached(); // carica anche le kcal ingerite
    return stats;
  }

  // Getter cache per le stats di oggi (null se non ancora caricate)
  WorkoutDayStats? get todayStats {
    final now = DateTime.now();
    final key = DateTime(now.year, now.month, now.day);
    return _dayStatsCache[key];
  }

  // DISTANZE / DURATE / CALORIE – ultimi N giorni (-> renderizzazione dei grafici)
  List<Map<String, dynamic>> get recentDistances => _recentDistances; // km
  List<Map<String, dynamic>> get recentDurations => _recentDurations; // seconds
  List<Map<String, dynamic>> get recentCalories => _recentCalories;   // kcal

  Future<void> loadLast10DaysDistances({int days = 10}) async {
    final now = DateTime.now();
    final List<Map<String, dynamic>> dist = [];

    for (int i = 0; i < days; i++) {
      final day = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: i));
      final s = await loadWorkoutStats(day);
      dist.add({'date': s.day, 'km': s.distanceKm});
    }

    dist.sort((a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));
    _recentDistances = dist;
    notifyListeners();
  }

  // seconds: attraverso il widget si converte in minuti
  Future<void> loadLast10DaysDurations({int days = 10}) async {
    final now = DateTime.now();
    final List<Map<String, dynamic>> dur = [];

    for (int i = 0; i < days; i++) {
      final day = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: i));
      final s = await loadWorkoutStats(day);
      dur.add({'date': s.day, 'seconds': s.duration.inSeconds});
    }

    dur.sort((a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));
    _recentDurations = dur;
    notifyListeners();
  }

  Future<void> loadLast10DaysCalories({int days = 10}) async {
    final now = DateTime.now();
    final List<Map<String, dynamic>> kcal = [];

    for (int i = 0; i < days; i++) {
      final day = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: i));
      final s = await loadWorkoutStats(day);
      kcal.add({'date': s.day, 'kcal': s.caloriesKcal});
    }

    kcal.sort((a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));
    _recentCalories = kcal;
    notifyListeners();
  }

  // Serie delle proprie performance (-> grafici dei massimali)
  Map<String, List<Map<String, dynamic>>> get performanceSeries => _performanceSeries;
  bool get hasComputedSeries => _computedSeries;

  void computePerformanceSeries() {
    final recs = records.performanceRecords;

    final Map<String, List<Map<String, dynamic>>> out = {
      'Squat': [],
      'Distensioni su panca': [],
      'Stacco da terra': [],
    };

    for (final r in recs) {
      final name = (r.exercise ?? '').toLowerCase();
      final lw = (r.liftedWeight ?? 0).toDouble();
      if (lw <= 0) continue;

      if (name == 'squat') {
        out['Squat']!.add({'date': r.date, 'weight': lw});
      } else if (name == 'distensioni su panca' ||
          name == 'panca' ||
          name == 'bench press') {
        out['Distensioni su panca']!
            .add({'date': r.date, 'weight': lw});
      } else if (name == 'stacco da terra' || name == 'deadlift') {
        out['Stacco da terra']!.add({'date': r.date, 'weight': lw});
      }
    }

    for (final k in out.keys) {
      out[k]!.sort((a, b) =>
          (a['date'] as DateTime).compareTo(b['date'] as DateTime));
    }

    _performanceSeries = out;
    _computedSeries = true;
    notifyListeners();
  }
}