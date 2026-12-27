import 'dart:io';
import 'package:flutter/material.dart';

import '../../models/exercise.dart';
import '../../models/full_workout_routine.dart';
import '../../models/muscle_groups.dart';
import '../../models/routine_day.dart';
import '../../models/routine_day_with_exercises.dart';
import '../../models/workout_routine.dart';
import '../../services/exercise_repository.dart';

class AddRoutineDaysScreen extends StatefulWidget {
  const AddRoutineDaysScreen({
    super.key,
    required this.name,
    required this.selectedIndexes, // 0..6 (Lun..Dom)
    required this.initialFull,
    this.exerciseCache = const {},
    required this.onSaveFinal,
  });

  final String name;
  final List<int> selectedIndexes;
  final FullWorkoutRoutine? initialFull;
  final Map<int, Exercise> exerciseCache;
  final Future<void> Function(WorkoutRoutine routine, List<RoutineDay> days)
  onSaveFinal;

  @override
  State<AddRoutineDaysScreen> createState() => _AddRoutineDaysScreenState();
}

class _AddRoutineDaysScreenState extends State<AddRoutineDaysScreen> {
  final _exRepo = ExerciseRepository();

  late final List<_DayDraft> _draftDays;

  String get _title {
    return widget.initialFull != null ? 'Modifica scheda' : 'Crea nuova scheda';
  }

  int _currentStep = 0; // indice del giorno corrente nello stepper
  bool _showSummary = false;
  bool _saving = false;

  static const _dayFull = [
    'Lunedì',
    'Martedì',
    'Mercoledì',
    'Giovedì',
    'Venerdì',
    'Sabato',
    'Domenica'
  ];

  _DayDraft get _currentDay => _draftDays[_currentStep];

  @override
  void initState() {
    super.initState();
    // crea il modello bozza per i giorni selezionati nello step 1
    _draftDays = widget.selectedIndexes
        .map((i) => _DayDraft(dayIndex: i, title: _dayFull[i]))
        .toList();

    final initial = widget.initialFull;
    if (initial != null) {
      for (final d in initial.days) {
        if (!widget.selectedIndexes.contains(d.dayIndex)) continue;
        final draft = _draftDays.firstWhere((x) => x.dayIndex == d.dayIndex);

        final Map<String, List<RoutineDayWithExercises>> byGroup = {};
        for (final e in d.exercises) {
          byGroup.putIfAbsent(e.muscleGroup, () => []).add(e);
        }

        for (final entry in byGroup.entries) {
          final group = _GroupDraft(entry.key);
          for (final e in entry.value) {
            final ex = widget.exerciseCache[e.exerciseId];
            final thumb = (ex == null)
                ? ''
                : ((ex.gifUri?.isNotEmpty ?? false)
                ? ex.gifUri!
                : (ex.imageUri ?? ''));
            group.exercises.add(
              _ExerciseDraft(e.exerciseId, ex!.name, e.sets, e.reps, thumb),
            );
          }
          draft.groups.add(group);
        }
      }
    }
  }

  // -------------------- Azioni di editing --------------------

  Future<void> _addGroup(_DayDraft day) async {
    String tmp = MuscleGroups.petto;
    final group = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).scaffoldBackgroundColor,
        title: const Text('Aggiungi gruppo muscolare', style: TextStyle(color: Colors.white)),
        content: StatefulBuilder(
          builder: (ctx, setS) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: MuscleGroups.all.map((g) {
                  return RadioListTile<String>(
                    title: Text(g, style: const TextStyle(color: Colors.white)),
                    value: g,
                    activeColor: Theme.of(context).primaryColor,
                    groupValue: tmp,
                    onChanged: (v) => setS(() => tmp = v!),
                  );
                }).toList(),
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla',
                style: TextStyle(color: Colors.redAccent)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, tmp),
            child: const Text('Aggiungi'),
          ),
        ],
      ),
    );

    if (group == null) return;
    setState(() => day.groups.add(_GroupDraft(group)));
  }

  Future<void> _addExercise(_GroupDraft g) async {
    // 1) carica esercizi del gruppo
    final list = await _exRepo.loadByMuscleGroup(g.muscleGroup);
    if (!mounted) return;
    if (list.isEmpty) {
      _snack('Nessun esercizio disponibile per ${g.muscleGroup}.');
      return;
    }

    Exercise? tmp = list.first;

    final Exercise? selected = await showDialog<Exercise>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).scaffoldBackgroundColor,
        title: Text('Aggiungi esercizio (${g.muscleGroup})',
            style: const TextStyle(color: Colors.white)),
        content: StatefulBuilder(
          builder: (ctx, setS) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: list.map((e) {
                  return RadioListTile<Exercise>(
                    title: Text(e.name, style: const TextStyle(color: Colors.white)),
                    value: e,
                    groupValue: tmp,
                    activeColor: Theme.of(context).primaryColor,
                    onChanged: (v) => setS(() => tmp = v),
                  );
                }).toList(),
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla', style: TextStyle(color: Colors.redAccent)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, tmp),
            child: const Text('Aggiungi'),
          ),
        ],
      ),
    );

    if (selected == null) return;

    // 3) per Extra non chiediamo serie x ripetizioni
    int sets = 0;
    String reps = '';
    if (g.muscleGroup != MuscleGroups.extra) {
      final sr = await _askSetsReps(context);
      if (sr == null) return;
      sets = sr.$1;
      reps = sr.$2;
    }

    // 4) thumbnail e aggiunta
    final thumb = (selected.gifUri?.isNotEmpty ?? false)
        ? selected.gifUri!
        : (selected.imageUri ?? '');

    setState(() {
      g.exercises.add(
        _ExerciseDraft(selected.id!, selected.name, sets, reps, thumb),
      );
    });
  }

  // Dialog "4x10" / "4 x 10" / "4*10"
  Future<(int, String)?> _askSetsReps(BuildContext ctx) async {
    final ctrl = TextEditingController();
    (int, String)? result;
    await showDialog(
      context: ctx,
      builder: (c) {
        final t = Theme.of(c).textTheme;
        return AlertDialog(
          backgroundColor: Theme.of(c).scaffoldBackgroundColor,
          title: const Text('Serie × Ripetizioni', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'Es. 4x10 (anche 4 x 10 o 4*10)',
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Formato accettato: 4x10 / 4 x 10 / 4*10',
                  style: t.bodySmall?.copyWith(color: Colors.white70),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Annulla',
                  style: TextStyle(color: Colors.redAccent)),
            ),
            FilledButton(
              onPressed: () {
                final parsed = _parseSetsReps(ctrl.text);
                if (parsed == null) return;
                result = parsed;
                Navigator.pop(c);
              },
              child: const Text('Conferma'),
            ),
          ],
        );
      },
    );
    return result;
  }

  (int, String)? _parseSetsReps(String raw) {
    final s =
    raw.trim().toLowerCase().replaceAll(' ', '').replaceAll('*', 'x');
    final parts = s.split('x');
    if (parts.length != 2) {
      _snack('Formato non valido. Usa 4x10, 4 x 10 o 4*10.');
      return null;
    }
    final sets = int.tryParse(parts[0]);
    final reps = int.tryParse(parts[1]);
    if (sets == null || sets <= 0 || reps == null || reps <= 0) {
      _snack('Inserisci numeri positivi per serie e ripetizioni.');
      return null;
    }
    return (sets, reps.toString());
  }

  // -------------------- Validazioni + Navigazione --------------------

  void _nextStep() {
    // se l’ultimo giorno è completo → riepilogo
    if (_currentStep >= _draftDays.length - 1) {
      _toSummary();
      return;
    }
    setState(() => _currentStep += 1);
  }

  void _prevStep() {
    if (_currentStep == 0) {
      Navigator.pop(context, false);
    } else {
      setState(() => _currentStep -= 1);
    }
  }

  void _toSummary() {
    if (!_validateDraft()) return;
    setState(() => _showSummary = true);
  }

  bool _validateDraft() {

    // Ogni giorno scelto deve avere almeno un gruppo muscolare
    for (final d in _draftDays) {
      if(d.groups.isEmpty){
        _snack('Aggiungi almeno un gruppo muscolare nel giorno di ${d.title}.');
        return false;
      }

      //Ogni gruppo scelto deve avere almeno un esercizio
      for (final g in d.groups) {
        if (g.exercises.isEmpty) {
          _snack('Il gruppo ${g.muscleGroup} nel giorno ${d.title} non ha esercizi.');
          return false;
        }
        if (g.muscleGroup != MuscleGroups.extra) {
          for (final e in g.exercises) {
            if (e.sets <= 0 || e.reps.trim().isEmpty) {
              _snack(
                  'Controlla serie×ripetizioni per ${e.name} in ${g.muscleGroup} (${d.title}).');
              return false;
            }
          }
        }
      }
    }
    return true;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    // mapping draft -> modelli DB
    final days = <RoutineDay>[];
    for (final d in _draftDays) {
      if(d.groups.isEmpty) continue;

      final all = <RoutineDayWithExercises>[];
      var order = 0;
      for (final g in d.groups) {
        for (final ex in g.exercises) {
          all.add(
            RoutineDayWithExercises(
              id: null,
              dayId: null,
              exerciseId: ex.exerciseId,
              sets: ex.sets,
              reps: ex.reps,
              sortOrder: order++,
              muscleGroup: g.muscleGroup,
            ),
          );
        }
      }
      if(all.isEmpty) continue;
      days.add(
        RoutineDay(
          id: null,
          routineId: null,
          dayIndex: d.dayIndex,
          title: d.title,
          exercises: all,
        ),
      );
    }

    final routine = WorkoutRoutine(
      id: null,
      name: widget.name,
      isCustom: true,
      isFavourite: false,
    );

    // Salvataggio (usa il repo dell’app)
    await widget.onSaveFinal(routine, days);

    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.pop(context, true);
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  // ------------------------------ UI ------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        Text(_showSummary ? 'Riepilogo scheda' : _title),
        actions: [
          if (!_showSummary)
            IconButton(
              tooltip: 'Vai al riepilogo',
              onPressed: _toSummary,
              icon: const Icon(Icons.summarize),
            ),
        ],
      ),
      body: SafeArea(
        child: _showSummary ? _buildSummary(context) : _buildDayEditor(context),
      ),
      bottomNavigationBar:
      _showSummary ? _buildSummaryBar(context) : _buildStepperBar(context),
    );
  }

  // Editor singolo giorno
  Widget _buildDayEditor(BuildContext context) {
    final day = _currentDay;
    final primary = Theme.of(context).primaryColor;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        // Header stepper
        Row(
          children: [
            Text(
              'Giorno ${_currentStep + 1} di ${_draftDays.length}',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            Text(day.title,
                style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 12),

        // Gruppi già aggiunti
        ...day.groups.map((g) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _GroupCard(
            group: g,
            onAddExercise: () => _addExercise(g),
            onRemove: () => setState(() => day.groups.remove(g)),
          ),
        )),

        // Aggiungi gruppo
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('AGGIUNGI GRUPPO MUSCOLARE'),
            onPressed: () => _addGroup(day),
            style: OutlinedButton.styleFrom(
              foregroundColor: primary,
              side: BorderSide(color: primary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummary(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      itemCount: _draftDays.length,
      itemBuilder: (_, i) {
        final d = _draftDays[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 8),
              ...d.groups.map(
                    (g) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(g.muscleGroup, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: Colors.white)),
                      const SizedBox(height: 6),
                      ...g.exercises.map(
                            (e) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .primaryColor
                                .withOpacity(.25),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              _Thumb(path: e.thumbPath, size: 64),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      e.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                          fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      (g.muscleGroup ==
                                          MuscleGroups.extra)
                                          ? 'Attività extra'
                                          : '${e.sets} x ${e.reps}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Barre inferiori
  Widget _buildStepperBar(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _prevStep,
                child: Text(_currentStep == 0 ? 'ANNULLA' : 'INDIETRO'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _nextStep,
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                    _currentStep == _draftDays.length - 1 ? 'RIEPILOGO' : 'AVANTI'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryBar(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _showSummary = false),
                child: const Text('INDIETRO'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _saving
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Text('SALVA'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- Group Card (drag & drop + thumbnails) --------------------

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.onAddExercise,
    required this.onRemove,
  });

  final _GroupDraft group;
  final VoidCallback onAddExercise;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(.15),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: _GroupCardBody(
        group: group,
        t: Theme.of(context).textTheme,
        primary: Theme.of(context).primaryColor,
        onAddExercise: onAddExercise,
        onRemove: onRemove,
      ),
    );
  }
}

class _GroupCardBody extends StatefulWidget {
  const _GroupCardBody({
    required this.group,
    required this.t,
    required this.primary,
    required this.onAddExercise,
    required this.onRemove,
  });

  final _GroupDraft group;
  final TextTheme t;
  final Color primary;
  final VoidCallback onAddExercise;
  final VoidCallback onRemove;

  @override
  State<_GroupCardBody> createState() => _GroupCardBodyState();
}

class _GroupCardBodyState extends State<_GroupCardBody> {
  @override
  Widget build(BuildContext context) {
    final g = widget.group;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // header gruppo
        Row(
          children: [
            Expanded(
              child: Text(
                g.muscleGroup,
                style: widget.t.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
            IconButton(
              onPressed: widget.onRemove,
              icon: const Icon(Icons.delete),
              color: Colors.redAccent,
              tooltip: 'Rimuovi gruppo',
            ),
          ],
        ),
        const SizedBox(height: 8),

        // lista esercizi riordinabile
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: g.exercises.length,
          onReorder: (oldIndex, newIndex) {
            setState(() {
              if (newIndex > oldIndex) newIndex -= 1;
              final item = g.exercises.removeAt(oldIndex);
              g.exercises.insert(newIndex, item);
            });
          },
          itemBuilder: (_, i) {
            final e = g.exercises[i];
            final sr = (g.muscleGroup == MuscleGroups.extra)
                ? ''
                : ' · ${e.sets} x ${e.reps}';
            return Container(
              key: ValueKey('ex-${e.exerciseId}-$i'),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  _Thumb(path: e.thumbPath),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${e.name}$sr',
                      style: widget.t.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // rimuovi singolo esercizio
                  IconButton(
                    tooltip: 'Rimuovi esercizio',
                    icon: const Icon(Icons.close),
                    color: Colors.redAccent,
                    onPressed: () => setState(() => g.exercises.removeAt(i)),
                  ),
                  const Icon(Icons.drag_indicator, color: Colors.white70),
                ],
              ),
            );
          },
        ),

        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: widget.onAddExercise,
            style: FilledButton.styleFrom(
              backgroundColor: widget.primary,
              foregroundColor: Colors.black,
            ),
            child: const Text('AGGIUNGI ESERCIZIO'),
          ),
        ),
      ],
    );
  }
}

// ----------------------- Draft models (in-memory) ---------------------------

class _DayDraft {
  _DayDraft({required this.dayIndex, required this.title});
  final int dayIndex;
  final String title;
  final List<_GroupDraft> groups = [];
}

class _GroupDraft {
  _GroupDraft(this.muscleGroup);
  final String muscleGroup;
  final List<_ExerciseDraft> exercises = [];
}

class _ExerciseDraft {
  _ExerciseDraft(
      this.exerciseId, this.name, this.sets, this.reps, this.thumbPath);
  final int exerciseId;
  final String name;
  final int sets; // 0 per Extra
  final String reps; // '' per Extra
  final String thumbPath; // gif o immagine (altrimenti icona pesetto)
}

// ----------------------------- Thumbnail -----------------------------------

class _Thumb extends StatelessWidget {
  const _Thumb({required this.path, this.size = 56});
  final String path;
  final double size;

  bool get _isAsset => path.startsWith('assets/');
  bool get _isFile => path.isNotEmpty && !_isAsset;

  @override
  Widget build(BuildContext context) {
    final border = BorderRadius.circular(8);
    final bg = Colors.black.withOpacity(.15);

    Widget content;

    if (path.isEmpty) {
      // nessuna immagine: mostra solo icona pesetto
      content = const Icon(Icons.fitness_center, color: Colors.white70);
    } else if (_isAsset) {
      content = Image.asset(
        path,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
        const Icon(Icons.fitness_center, color: Colors.white70),
      );
    } else if (_isFile && File(path).existsSync()) {
      content = Image.file(
        File(path),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
        const Icon(Icons.fitness_center, color: Colors.white70),
      );
    } else {
      content = const Icon(Icons.fitness_center, color: Colors.white70);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: border,
      ),
      clipBehavior: Clip.antiAlias,
      child: ClipRRect(
        borderRadius: border,
        child: content,
      ),
    );
  }
}