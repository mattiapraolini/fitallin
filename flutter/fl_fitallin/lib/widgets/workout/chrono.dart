import 'package:fl_fitallin/widgets/workout/summary_row.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/exercise.dart';
import '../../models/exercise_session.dart';
import '../../providers/exercise_session_provider.dart';
import '../../services/exercise_session_repository.dart';
import '../../util/steps.dart';
import '../../util/time_format.dart';

class ChronoPanel extends StatelessWidget {
  const ChronoPanel({super.key,
    required this.exercise,
    required this.sessionConfig,
    required this.onSessionSaved,
    required this.sessionRepo,
  });

  final Exercise exercise;
  final ExerciseSessionConfig sessionConfig;
  final ValueChanged<ExerciseSessionResult>? onSessionSaved;
  final ExerciseSessionRepository sessionRepo;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ExerciseSessionProvider(
        exercise: exercise,
        config: sessionConfig,
      )..restore(),
      child: ChronoView(
        exercise: exercise,
        sessionRepo: sessionRepo,
        onSessionSaved: onSessionSaved,
      ),
    );
  }
}

class ChronoView extends StatefulWidget {
  const ChronoView({super.key,
    required this.exercise,
    required this.sessionRepo,
    required this.onSessionSaved,
  });

  final Exercise exercise;
  final ExerciseSessionRepository sessionRepo;
  final ValueChanged<ExerciseSessionResult>? onSessionSaved;

  @override
  State<ChronoView> createState() => _ChronoViewState();
}
class _ChronoViewState extends State<ChronoView> {
  bool _autoHandled = false;               // evita doppi salvataggi/dialog
  ExerciseSessionProvider? _provider;      // provider attualmente osservato

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newProvider = context.read<ExerciseSessionProvider>();
    if (!identical(_provider, newProvider)) {
      // stacca dal vecchio (se c'era)
      _provider?.removeListener(_onProviderChange);
      // aggiorna ref e attacca al nuovo
      _provider = newProvider;
      _provider!.addListener(_onProviderChange);
    }
  }

  @override
  void dispose() {
    _provider?.removeListener(_onProviderChange);
    super.dispose();
  }

  Future<void> _onProviderChange() async {
    if (_autoHandled) return;
    final provider = _provider;
    if (provider == null) return;

    debugPrint('[Chrono] phase=${provider.phase} elapsed=${provider.elapsed} '
        'sets=${provider.perSetSeconds} rests=${provider.perRestSeconds}');

    if (provider.phase != ExerciseSessionPhase.finished) return;

    _autoHandled = true;
    final result = provider.buildResult();
    debugPrint('[Chrono] FINISHED -> save extra=${result.isExtra} '
        'active=${result.totalActiveSeconds}s rest=${result.perRestSeconds} '
        'steps=${result.totalSteps} km=${result.distanceKm}');

    await widget.sessionRepo.save(result);
    debugPrint('[Chrono] saved to DB');
    widget.onSessionSaved?.call(result);

    final repo = ExerciseSessionRepository();
    final today = DateTime.now();
    final totals = await repo.getExtraDayTotals(today);
    debugPrint('[DB] EXTRA totals today: steps=${totals['steps']} km=${totals['km']}');

    await showSummaryDialog(result);
    await provider.clearPersisted();

    if (mounted) Navigator.pop(context, true);
  }

  Future<void> showSummaryDialog(ExerciseSessionResult result) async {
    // Tempi
    final totalExec = result.isExtra
        ? result.totalActiveSeconds
        : result.perSetSeconds.fold<int>(0, (a, b) => a + b);
    final totalRest = result.perRestSeconds.fold<int>(0, (a, b) => a + b);
    final tot = totalExec + totalRest;

    // Passi/distanza (solo EXTRA e > 0)
    final showSteps = result.isExtra && (result.totalSteps > 0);
    final showKm    = result.isExtra && (result.distanceKm > 0);

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          'Esercizio ${widget.exercise.name} completato!',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SummaryRow(label: "Tempo d'esecuzione", value: fmt(totalExec)),
            SummaryRow(label: 'Tempo di riposo',   value: fmt(totalRest)),
            SummaryRow(label: 'Tempo totale',      value: fmt(tot)),
            if (showSteps) SummaryRow(label: 'Passi', value: '${result.totalSteps}'),
            if (showKm)
              SummaryRow(label: 'Distanza (km)', value: result.distanceKm.toStringAsFixed(2).replaceAll('.', ',')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExerciseSessionProvider>();
    final stepBased = isStepBasedName(widget.exercise.name);


    final isExtra = provider.totalSets == 0;
    final title = isExtra
        ? 'Durata sessione'
        : 'Serie ${provider.currentSetNumber}/${provider.totalSets}';

    Widget primaryButton() {
      switch (provider.phase) {
        case ExerciseSessionPhase.idle:
          return SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () async {
                if (isExtra) {
                  await ensureActivityPermissionIfNeeded(
                      stepBased: stepBased,
                      onDenied: (msg) => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Permesso negato: passi e distanze non verranno registrati'),
                            duration: Duration(seconds: 4),
                          )
                      )
                  );
                }
                provider.startSession();
              },
              child: Text(isExtra ? 'AVVIA SESSIONE' : 'AVVIA SERIE'),
            ),
          );

        case ExerciseSessionPhase.running:
          return SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: provider.endSet,
              child: const Text('TERMINA SERIE'),
            ),
          );

        case ExerciseSessionPhase.recovery:
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(onPressed: null, child: const Text('IN RECUPERO...')),
              const SizedBox(height: 8),
              Text(
                'Recupero: ${provider.recoveryRemaining}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: provider.skipRecovery,
                child: const Text('SALTA RECUPERO'),
              ),
            ],
          );

        case ExerciseSessionPhase.runningExtra:
          return Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: provider.pauseExtra,
                  child: const Text('PAUSA'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: provider.endExtra,
                  child: const Text('TERMINA'),
                ),
              ),
            ],
          );

        case ExerciseSessionPhase.pausedExtra:
          return Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: provider.resumeExtra,
                  child: const Text('RIPRENDI'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: provider.endExtra,
                  child: const Text('TERMINA'),
                ),
              ),
            ],
          );

        case ExerciseSessionPhase.finished:
        // fallback manuale (di solito il listener ha già salvato/chiuso)
          return SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.check),
              label: const Text('ESERCIZIO COMPLETATO!'),
              onPressed: () => showSummaryDialog(provider.buildResult()),
            ),
          );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          provider.elapsed,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 12),
        primaryButton(),
      ],
    );
  }
}