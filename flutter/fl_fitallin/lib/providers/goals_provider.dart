import 'package:flutter/material.dart';
import '../services/goals_preferences.dart';
import '../providers/profile_provider.dart';
import '../providers/stats_provider.dart';

class GoalsProvider with ChangeNotifier {
  final GoalsPreferences _prefs = GoalsPreferences();

  ProfileProvider? _profile;
  StatsProvider? _stats;
  bool _bootstrapped = false;

  void attach(ProfileProvider p, StatsProvider s) {
    final same = identical(_profile, p) && identical(_stats, s);
    _profile = p; _stats = s;
    if (_bootstrapped || same) return;

    // Inizia solo quando le dipendenze sono pronte
    if (p.isInitialized && s.ready) {
      Future.microtask(() async {
        if (_bootstrapped) return;
        await loadGoals(p, s);
        _bootstrapped = true;
        notifyListeners();
      });
    }
  }

  bool get bootstrapped => _bootstrapped;

  // Obiettivo idrico
  bool _autoMode = true;
  double _autoValue = 0;
  double? _customValue;

  bool get autoMode => _autoMode;
  double get autoValue => _autoValue;
  double? get customValue => _customValue;
  double get selectedGoal => _autoMode ? _autoValue : (_customValue ?? _autoValue);

  // Obiettivo di peso
  double? _targetWeight;
  DateTime? _targetDate;
  DateTime? _creationDate;
  double? _startWeight; // peso iniziale per l'obiettivo

  double? get targetWeight => _targetWeight;
  DateTime? get targetDate => _targetDate;
  DateTime? get creationDate => _creationDate;
  double? get startWeight => _startWeight;

  // Caricamento dati dai preferences
  Future<void> loadGoals(ProfileProvider profile, StatsProvider stats) async {
    if(_bootstrapped) return;
    // Carica l'obiettivo di peso
    _targetWeight = await _prefs.getTargetWeight();
    _targetDate = await _prefs.getTargetDate();
    _creationDate = await _prefs.getCreationDate();
    _startWeight = await _prefs.getStartWeight();

    // startWeight usa il peso più recente
    if (_startWeight == null || _startWeight! <= 0) {
      final lw = stats.latestWeight;
      if (lw > 0) {
        _startWeight = lw;
        await _prefs.saveStartWeight(_startWeight);
      }
    }

    // Carica obiettivo idrico
    _autoMode = await _prefs.getAutoMode() ?? true;
    _autoValue = await _prefs.getAutoValue() ?? 0;
    _customValue = await _prefs.getCustomValue();

    // Se non esiste ancora un valore auto calcolato e l'auto è attivo, viene calcolato
    if (_autoValue == 0 && _autoMode) {
      final latestWeight = stats.latestWeight;
      if (latestWeight > 0) {
        _autoValue = _calculateWaterGoal(
          weight: latestWeight,
          lifestyle: profile.userData.lifestyle,
        );
        await _prefs.saveAutoValue(_autoValue);
      }
    }

    _bootstrapped = true;
    notifyListeners();
  }

  // Imposta un NUOVO obiettivo di peso
  Future<void> setWeightGoal({
    required double currentWeight,
    double? targetWeight,
    DateTime? targetDate,
  }) async {
    if (targetWeight != null && targetWeight > 0) {
      _targetWeight = targetWeight;
    } else {
      _targetWeight = null;
    }

    if (targetDate != null && !targetDate.isBefore(DateTime.now())) {
      _targetDate = targetDate;
    } else {
      _targetDate = null;
    }

    _creationDate = DateTime.now();
    _startWeight = currentWeight;

    await _prefs.saveTargetWeight(_targetWeight);
    await _prefs.saveTargetDate(_targetDate);
    await _prefs.saveCreationDate(_creationDate);
    await _prefs.saveStartWeight(_startWeight);

    notifyListeners();
  }

  // Aggiornamento obiettivo idrico
  void updateAutoWaterGoal({required double weight, required String lifestyle}) {
    if (_autoMode) {
      final newAutoValue = _calculateWaterGoal(weight: weight, lifestyle: lifestyle);
      if (newAutoValue != _autoValue) {
        _autoValue = newAutoValue;
        _prefs.saveAutoValue(newAutoValue);
        notifyListeners();
      }
    }
  }

  // Salvataggio obiettivo idrico
  Future<void> setWaterGoal({
    required bool autoMode,
    required double autoValue,
    double? customValue,
  }) async {
    _autoMode = autoMode;
    _autoValue = autoValue;

    if (customValue != null && customValue <= 0) {
      _customValue = _autoValue;
    } else {
      _customValue = customValue;
    }

    await _prefs.saveAutoMode(autoMode);
    await _prefs.saveAutoValue(autoValue);
    await _prefs.saveCustomValue(_customValue);

    notifyListeners();
  }

  // Calcolo valore(AUTO) obiettivo idrico
  double _calculateWaterGoal({required double weight, required String lifestyle}) {
    final multiplier = {
      'sedentario': 30,
      'leggermente attivo': 35,
      'molto attivo': 45,
      'estremamente attivo': 50,
    }[lifestyle.toLowerCase()] ?? 40;

    return weight * multiplier;
  }
}