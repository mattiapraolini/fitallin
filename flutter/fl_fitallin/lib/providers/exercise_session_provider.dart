import 'dart:async';
import 'package:fl_fitallin/models/record_data.dart';
import 'package:fl_fitallin/services/repository/records_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pedometer/pedometer.dart';

import '../models/exercise.dart';
import '../models/exercise_session.dart';
import '../services/profile_preferences.dart';
import '../util/steps.dart';
import '../util/time_format.dart';

enum ExerciseSessionPhase {
  idle, running, recovery, runningExtra, pausedExtra, finished,
}

class ExerciseSessionProvider extends ChangeNotifier {
  ExerciseSessionProvider({
    required this.exercise,
    required this.config,
  })  : _totalSets = (config.sets ?? 0).clamp(0, 1000),
        _recoveryTargetSec = _normalizeRecovery(config, exercise) {
    _loadStrideFromProfile();
  }

  // Input
  final Exercise exercise;
  final ExerciseSessionConfig config;

  // Stato base
  ExerciseSessionPhase _phase = ExerciseSessionPhase.idle;
  ExerciseSessionPhase get phase => _phase;

  final int _totalSets; // 0 => EXTRA
  int get totalSets => _totalSets;

  int _currentSetIndex = 0; // 0-based
  int get currentSetNumber => (_totalSets == 0) ? 0 : (_currentSetIndex + 1);

  DateTime? _runStartedAt;
  DateTime? _recoveryStartedAt;

  // Namespace per persistenza (chiavi uniche per esercizio+giorno)
  String get _ns {
    final did = exercise.id ?? -1;
    final day = DateTime(config.date.year, config.date.month, config.date.day).toIso8601String();
    return 'session_${did}_$day';
  }
  String _k(String f) => '$_ns::$f';

  // Crono serie
  int _elapsedSec = 0; // cache visiva
  int get elapsedSec {
    if (_runStartedAt != null &&
        (_phase == ExerciseSessionPhase.running || _phase == ExerciseSessionPhase.runningExtra)) {
      return DateTime.now().difference(_runStartedAt!).inSeconds;
    }
    return _elapsedSec;
  }
  String get elapsed => fmt(elapsedSec);

  // Crono recupero
  final int _recoveryTargetSec;
  int _recoveryElapsedSec = 0; // cache visiva
  int get recoveryElapsedSec {
    if (_recoveryStartedAt != null && _phase == ExerciseSessionPhase.recovery) {
      return DateTime.now().difference(_recoveryStartedAt!).inSeconds;
    }
    return _recoveryElapsedSec;
  }
  String get recoveryRemaining =>
      fmt((_recoveryTargetSec - recoveryElapsedSec).clamp(0, 24 * 3600));
  int get recoveryRemainingInt =>
      (_recoveryTargetSec - recoveryElapsedSec).clamp(0, 24 * 3600);

  // Storici
  final List<int> _perSetSeconds = <int>[];
  final List<int> _perRestSeconds = <int>[];
  List<int> get perSetSeconds => List.unmodifiable(_perSetSeconds);
  List<int> get perRestSeconds => List.unmodifiable(_perRestSeconds);

  // Steps & distanza
  // stream pedometer (valori cumulativi dal boot)
  StreamSubscription<StepCount>? _stepSub;
  int? _lastSensorSteps;         // ultimo valore grezzo letto dal sensore
  int? _sessionBaseline;         // valore di ev.steps al riavvio dello schermo
  int _stepOffset = 0;             // passi accumulati con schermo spento
  bool _stepsActive = false;     // conteggio abilitato (solo quando la sessione è in corso)
  int _steps = 0;                // passi accumulati DURANTE la sessione corrente
  int get steps => _steps;

  double _strideMeters = 0.76;   // stima lunghezza passo (metri)
  double get strideMeters => _strideMeters;
  double get distanceKm => (_steps * _strideMeters) / 1000.0;

  bool get _isStepBased => isStepBasedName(exercise.name);

  // Timer UI
  Timer? _tickTimer;
  bool get _isExtra => (config.isExtra == true) || _totalSets == 0;

  void _startTicker({void Function()? onTick}) {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      onTick?.call();
      notifyListeners();
      _persist();
    });
  }

  void _stopTicker() {
    _tickTimer?.cancel();
    _tickTimer = null;
  }

  // CONTAPASSI: gestione stream

  void _ensureStepStreamStarted() {
    if (_stepSub != null) return;
    // Avvia lo stream del pedometro
    _stepSub = Pedometer.stepCountStream.listen(
      _onStepCount,
      onError: (e) {
        debugPrint('[Provider] Pedometer error: $e');
        // in caso di errore, disabilito conteggio (es. permessi negati)
        _stepsActive = false;
      },
      cancelOnError: false,
    );
  }

  void _onStepCount(StepCount ev) {
    // ev.steps è cumulativo, calcoliamo il delta tra due letture.
    final current = ev.steps;
    _lastSensorSteps = current;  //ultimo valore grezzo letto

    debugPrint('[Provider] Pedometer steps = $current active = $_stepsActive'
        'baseline = $_sessionBaseline offset = $_stepOffset');

    if(!_stepsActive) return;

    _sessionBaseline ??= current;
    final delta = current - _sessionBaseline!;
    if(delta >= 0 && delta < 50000) {
      _steps = _stepOffset + delta;
      _persist();
      notifyListeners();
    }
  }


  void _stopStepStream() async {
    await _stepSub?.cancel();
    _stepSub = null;
    _lastSensorSteps = null;
    _stepsActive = false;
  }

  void _setStepsActive(bool active) {
    if (!_isStepBased) return; // non contiamo nulla per esercizi non step-based
    _ensureStepStreamStarted();
    if (active) {
      _sessionBaseline = _lastSensorSteps;
    } else {
      _stepOffset = _steps;
      _sessionBaseline = null;
    }
    _stepsActive = active;
  }


  // Azioni pubbliche

  void startSession() async {
    final granted = await ensureActivityPermissionIfNeeded(stepBased: _isStepBased, onDenied: (msg) {
      debugPrint('[Provider] Pedometer permission denied: $msg');
      _stepsActive = false;
    }
    );
    _phase = _isExtra ? ExerciseSessionPhase.runningExtra
        : ExerciseSessionPhase.running;

    _runStartedAt = DateTime.now();
    _elapsedSec = 0;

    if (_isStepBased && granted) {
      _steps = 0; // azzera per la nuova sessione
      _sessionBaseline = null;
      _stepOffset = 0;
      _setStepsActive(true);
    } else {
      _setStepsActive(false);
    }

    _startTicker();
    _persist();
  }

  void endSet() {
    if (_phase != ExerciseSessionPhase.running) return;

    _stopTicker();
    _setStepsActive(false); // in recupero conteggio disabilitato

    final seconds = DateTime.now().difference(_runStartedAt!).inSeconds;
    _perSetSeconds.add(seconds);
    _elapsedSec = seconds;


    _phase = ExerciseSessionPhase.recovery;
    _recoveryElapsedSec = 0;
    _recoveryStartedAt = DateTime.now();
    _startTicker(onTick: () {
      if (recoveryElapsedSec >= _recoveryTargetSec) {
        _closeRecoveryAndPrepareNextSet();
      }
    });
    _persist();
  }

  void skipRecovery() {
    if (_phase != ExerciseSessionPhase.recovery) return;
    _closeRecoveryAndPrepareNextSet();
  }

  void pauseExtra() {
    if (_phase != ExerciseSessionPhase.runningExtra) return;
    _elapsedSec = elapsedSec;
    _runStartedAt = null;
    _stopTicker();
    _setStepsActive(false);
    _phase = ExerciseSessionPhase.pausedExtra;
    _persist();
    notifyListeners();
  }

  void resumeExtra() {
    if (_phase != ExerciseSessionPhase.pausedExtra) return;
    _phase = ExerciseSessionPhase.runningExtra;
    _runStartedAt = DateTime.now().subtract(Duration(seconds: _elapsedSec));
    _setStepsActive(true);
    _startTicker();
    _persist();
  }

  void endExtra() {
    if (!(_phase == ExerciseSessionPhase.runningExtra ||
        _phase == ExerciseSessionPhase.pausedExtra)) return;

    debugPrint('[Provider] recovery target = $_recoveryTargetSec');

    _stopTicker();
    _setStepsActive(false);

    final seconds = elapsedSec;
    _perSetSeconds.add(seconds);
    _elapsedSec = seconds;
    _runStartedAt = null;

    if (_recoveryTargetSec <= 0) {
      _phase = ExerciseSessionPhase.finished;
      _persist();
      notifyListeners();
      return;
    }

    _phase = ExerciseSessionPhase.recovery;
    _recoveryElapsedSec = 0;
    _recoveryStartedAt = DateTime.now();

    _startTicker(onTick: () {
      if (recoveryElapsedSec >= _recoveryTargetSec) {
        _perRestSeconds.add(recoveryElapsedSec);
        _stopTicker();
        _phase = ExerciseSessionPhase.finished;
        _persist();
        debugPrint('[Provider] EXTRA finished: exec=${_perSetSeconds} rest=${_perRestSeconds}');
        notifyListeners();
      }
    });
    _persist();
  }


  // Risultato e helper
  ExerciseSessionResult buildResult() {
    final totalActive = _perSetSeconds.fold<int>(0, (sum, v) => sum + v);
    return ExerciseSessionResult(
      exerciseId: exercise.id!,
      date: config.date,
      totalActiveSeconds: totalActive,
      perSetSeconds: List.unmodifiable(_perSetSeconds),
      perRestSeconds: List.unmodifiable(_perRestSeconds),
      isExtra: _isExtra,
      totalSteps: _isStepBased? _steps : 0,
      distanceKm: _isStepBased? distanceKm : 0,
    );
  }

  ExerciseSessionResult? buildResultOrNull() {
    if (_phase != ExerciseSessionPhase.finished) return null;
    return buildResult();
  }

  void _closeRecoveryAndPrepareNextSet() {
    _perRestSeconds.add(recoveryElapsedSec);
    _stopTicker();

    // reset caches
    _recoveryElapsedSec = 0;
    _elapsedSec = 0;

    // dopo il recupero si chiude la sessione
    if (_isExtra) {
      debugPrint('[Provider] closeRecovery (EXTRA) -> finished');
      _phase = ExerciseSessionPhase.finished;
      _persist();
      notifyListeners();
      return;
    }

    final bool lastSet = _currentSetIndex >= _totalSets - 1;
    if(lastSet) {
      debugPrint('[Provider] closeRecovery (LAST SET) -> finished');
      _phase = ExerciseSessionPhase.finished;
    } else {
      _currentSetIndex += 1;
      _phase = ExerciseSessionPhase.idle;
      debugPrint('[Provider] closeRecovery (NORMAL) -> idle; next setIndex = $_currentSetIndex');
    }

    _persist();
    notifyListeners();
  }

  static int _normalizeRecovery(ExerciseSessionConfig cfg, Exercise ex) {
    final raw = cfg.restSec ?? ex.recovery ?? 60;
    return raw.clamp(0, 3600);
  }
  // Persistenza

  Future<void> _persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_k('phase'), _phase.index);
    await p.setInt(_k('totalSets'), _totalSets);
    await p.setInt(_k('currentSetIndex'), _currentSetIndex);
    await p.setInt(_k('elapsedSec'), _elapsedSec);
    await p.setInt(_k('recoveryElapsedSec'), _recoveryElapsedSec);
    await p.setInt(_k('recoveryTargetSec'), _recoveryTargetSec);
    await p.setBool(_k('isExtra'), _isExtra);
    await p.setInt(_k('runStartedAt'), _runStartedAt?.millisecondsSinceEpoch ?? -1);
    await p.setInt(_k('recoveryStartedAt'), _recoveryStartedAt?.millisecondsSinceEpoch ?? -1);
    await p.setString(_k('perSetSeconds'), _perSetSeconds.join(','));
    await p.setString(_k('perRestSeconds'), _perRestSeconds.join(','));
    await p.setInt(_k('steps'), _steps);
    await p.setDouble(_k('strideMeters'), _strideMeters);
    await p.setInt(_k('lastSensorSteps'), _lastSensorSteps ?? -1);
    await p.setBool(_k('stepsActive'), _stepsActive);
    await p.setInt(_k('stepOffset'), _stepOffset);
    await p.setInt(_k('sessionBaseline'), _sessionBaseline ?? -1);
  }

  Future<void> clearPersisted() async {
    final p = await SharedPreferences.getInstance();
    for (final f in [
      'phase','totalSets','currentSetIndex','elapsedSec','recoveryElapsedSec',
      'recoveryTargetSec','isExtra','runStartedAt','recoveryStartedAt',
      'perSetSeconds','perRestSeconds','steps','strideMeters',
      'lastSensorSteps','stepsActive', 'stepOffset', 'sessionBaseline'
    ]) {
      await p.remove(_k(f));
    }
  }

  Future<void> restore() async {
    final p = await SharedPreferences.getInstance();
    if (!p.containsKey(_k('phase'))) return;

    _phase = ExerciseSessionPhase.values[p.getInt(_k('phase')) ?? 0];
    _currentSetIndex    = p.getInt(_k('currentSetIndex')) ?? 0;
    _elapsedSec         = p.getInt(_k('elapsedSec')) ?? 0;
    _recoveryElapsedSec = p.getInt(_k('recoveryElapsedSec')) ?? 0;

    final runMs = p.getInt(_k('runStartedAt')) ?? -1;
    final recMs = p.getInt(_k('recoveryStartedAt')) ?? -1;
    _runStartedAt      = runMs > 0 ? DateTime.fromMillisecondsSinceEpoch(runMs) : null;
    _recoveryStartedAt = recMs > 0 ? DateTime.fromMillisecondsSinceEpoch(recMs) : null;

    final setsCsv  = p.getString(_k('perSetSeconds')) ?? '';
    final restsCsv = p.getString(_k('perRestSeconds')) ?? '';
    _perSetSeconds
      ..clear()
      ..addAll(setsCsv.isEmpty ? const [] : setsCsv.split(',').where((e) => e.isNotEmpty).map(int.parse));
    _perRestSeconds
      ..clear()
      ..addAll(restsCsv.isEmpty ? const [] : restsCsv.split(',').where((e) => e.isNotEmpty).map(int.parse));

    _steps           = p.getInt(_k('steps')) ?? 0;
    _strideMeters    = p.getDouble(_k('strideMeters')) ?? _strideMeters;
    final lastRaw    = p.getInt(_k('lastSensorSteps')) ?? -1;
    _lastSensorSteps = lastRaw >= 0 ? lastRaw : null;
    _stepsActive     = p.getBool(_k('stepsActive')) ?? false;
    _stepOffset      = p.getInt(_k('stepOffset')) ?? 0;
    final sb = p.getInt(_k('sessionBaseline')) ?? -1;
    _sessionBaseline = sb >= 0 ? sb : null;


    // Riavvio timer UI + stream passi se serve
    switch (_phase) {
      case ExerciseSessionPhase.running:
      case ExerciseSessionPhase.runningExtra:
        _runStartedAt ??= DateTime.now().subtract(Duration(seconds: _elapsedSec));
        _startTicker();
        if (_isStepBased) {
          _ensureStepStreamStarted();
          _stepsActive = true; // serie in corso => contiamo
        }
        break;

      case ExerciseSessionPhase.recovery:
        _recoveryStartedAt ??=
            DateTime.now().subtract(Duration(seconds: _recoveryElapsedSec));
        _startTicker(onTick: () {
          if (recoveryElapsedSec >= _recoveryTargetSec) {
            if (_isExtra) {
              _perRestSeconds.add(recoveryElapsedSec);
              _stopTicker();
              _phase = ExerciseSessionPhase.finished;
              _persist();
              notifyListeners();
            } else {
              _closeRecoveryAndPrepareNextSet();
            }
          }
        });
        // Durante il recupero il conteggio viene disabilitato
        _stepsActive = false;
        _ensureStepStreamStarted();
        break;

      case ExerciseSessionPhase.pausedExtra:
        _stepsActive = false;
        _ensureStepStreamStarted();
        break;

      case ExerciseSessionPhase.idle:
      case ExerciseSessionPhase.finished:
      // Nessun timer presente -> niente conteggio
        _stepsActive = false;
        break;
    }

    notifyListeners();
  }

  // Profilo -> calcolo valore della lunghezza del passo(basata sul genere dell'utente)
  double _estimateStrideFromGenderAndHeight({required String? genderRaw, double? heightCm}) {
    final g = (genderRaw ?? '').toLowerCase();
    final isFemale = g.contains('female') || g.contains('femmina') || g.contains('donna');
    final isMale   = g.contains('male')   || g.contains('maschio') || g.contains('uomo');
    if(heightCm != null && heightCm > 0) {
      final heightMeters = heightCm / 100.0;
      if(isFemale) return heightMeters * 0.413;
      if(isMale) return heightMeters * 0.415;

      return heightMeters * 0.414;
    }
    if (isFemale) return 0.72;
    if (isMale)  return 0.80;
    return 0.76;
  }

  Future<void> _loadStrideFromProfile() async {
    try {
      final profile = await ProfilePreferences().loadProfile();
      final gender = profile.gender;

      final recordsRepo = RecordsRepository();
      final List<RecordData> biometric = await recordsRepo.getBiometricRecords();

      double? lastHeightCm;
      for (final r in biometric) {
        if (r.userHeight != null && r.userHeight! > 0) {
          lastHeightCm = r.userHeight;
          break;
        }
      }

      _strideMeters = _estimateStrideFromGenderAndHeight(genderRaw: gender, heightCm: lastHeightCm);
      notifyListeners();
    } catch (_) {
      // default
    }
  }

  @override
  void dispose() {
    _stopTicker();
    _stopStepStream();
    super.dispose();
  }
}