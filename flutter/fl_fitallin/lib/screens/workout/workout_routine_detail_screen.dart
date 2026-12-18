import 'dart:io';
import 'package:fl_fitallin/screens/workout/routine_screen.dart';
import 'package:fl_fitallin/services/repository/workout_summary_repository.dart';
import 'package:flutter/material.dart';
import "package:fl_fitallin/models/workout_routine.dart";
import 'package:fl_fitallin/services/repository/workout_repository.dart';
import 'package:fl_fitallin/services/exercise_repository.dart';
import 'package:fl_fitallin/models/exercise.dart';
import 'package:fl_fitallin/models/full_workout_routine.dart';
import 'package:fl_fitallin/models/routine_day.dart';
import 'package:fl_fitallin/screens/workout/exercise_details_sheet.dart';
import 'package:provider/provider.dart';
import '../../models/exercise_session.dart';
import '../../models/routine_day_with_exercises.dart';
import '../../providers/stats_provider.dart';
import '../../services/exercise_session_repository.dart';
import '../../widgets/workout/day_program_view.dart';
import '../../widgets/workout/day_section.dart';
import '../../widgets/workout/free_day_view.dart';
import 'add_routine_screen.dart';


class WorkoutRoutineDetailScreen extends StatefulWidget {
  const WorkoutRoutineDetailScreen({super.key, required this.routineId, this.weekday, this.day});

  final int routineId;
  final int? weekday;
  final DateTime? day;

  @override
  State<WorkoutRoutineDetailScreen> createState() => _WorkoutRoutineDetailScreenState();
}

class _WorkoutRoutineDetailScreenState extends State<WorkoutRoutineDetailScreen> {
  final WorkoutRepository _repo = WorkoutRepository();
  final ExerciseRepository _exRepo = ExerciseRepository();
  final WorkoutSummaryRepository _summaryRepo = WorkoutSummaryRepository();

  bool _loading = true;
  FullWorkoutRoutine? _full;
  WorkoutRoutine? get _routine => _full?.workoutRoutine;
  List<RoutineDay> get _days => _full?.days ?? [];
  final Map<int, Exercise> _exerciseCache = {};
  final Map<int, RoutineDayWithExercises> _plannedByExerciseId = {};
  RoutineDay? _selectedDay;
  final List<Exercise> _extraExercises = [];
  List<Exercise> _listExtra = [];
  bool get _openedFromCalendar => widget.weekday != null;


  // gruppi forzati da un plan manuale (null => mostra tutto)
  Set<String>? _muscleGroups;

  @override
  void initState() {
    super.initState();
    _load();
  }

  RoutineDay? _pickSelectedDay(FullWorkoutRoutine full, List<int>? favDays) {
    // weekday che vogliamo visualizzare (Monday=0..Sunday=6)
    final monday0Wanted = widget.day != null
        ? (widget.day!.weekday + 6) % 7
        : (widget.weekday ?? ((DateTime.now().weekday + 6) % 7));

    final isCustom = full.workoutRoutine.isCustom == true;

    // DEBUG
    debugPrint('isCustom=$isCustom '
        'planDays=${full.days.map((d) => d.dayIndex).toList()} '
        'favDays=${favDays ?? []} '
        'weekdayWanted=$monday0Wanted');

    if (isCustom) {
      // CUSTOM: dayIndex nella tabella è già il weekday → match diretto
      for (final d in full.days) {
        if ((d.dayIndex % 7) == monday0Wanted) return d;
      }
      return null; // giorno libero
    } else {
      // NON-CUSTOM: l’utente ha scelto i giorni (favDays)
      final allowed = (favDays ?? const <int>[]).map((d) => d % 7).toList()
        ..sort();

      // se il giorno non è stato scelto → giorno libero
      final pos = allowed.indexOf(monday0Wanted);
      if (pos < 0) return null;

      final dayCount = full.days.length;
      if (dayCount == 0) return null;
      final mappedIndex = pos % dayCount;
      return full.days[mappedIndex];
      // mappa POSIZIONE nel vettore dei giorni scelti → indice nel vettore dei giorni della routine
    }
  }

  // Come _pickSelectedDay, ma per una data arbitraria (usato per lo scambio tra giorni di allenamento)
  RoutineDay? _pickDayForDate(
      FullWorkoutRoutine full, List<int>? favDays, DateTime date) {
    final monday0Wanted = (date.weekday + 6) % 7;
    final isCustom = full.workoutRoutine.isCustom == true;

    if (isCustom) {
      for (final d in full.days) {
        if ((d.dayIndex % 7) == monday0Wanted) return d;
      }
      return null;
    } else {
      final allowed = (favDays ?? const <int>[]).map((d) => d % 7).toList()
        ..sort();
      final pos = allowed.indexOf(monday0Wanted);
      if (pos < 0) return null;

      final dayCount = full.days.length;
      if (dayCount == 0) return null;
      final mappedIndex = pos % dayCount;
      return full.days[mappedIndex];
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    // Carica routine completa (piani + giorni + esercizi)
    final full = await _repo.getFull(widget.routineId);
    if (full == null) {
      if (!mounted) return;
      setState(() {
        _full = null;
        _selectedDay = null;
        _muscleGroups = null;
        _loading = false;
        return;
      });

      if (widget.weekday != null) {
        await _loadExtraExercises();
        await _loadPlannedExtraExercises();
      }

      return;
    }

    // Se arrivo da calendario: prima verifica SKIP
    if (widget.day != null) {
      final skipped = await _repo.isSkipped(widget.day!);
      if (skipped) {
        if (!mounted) return;
        setState(() {
          _full = full;
          _selectedDay = null;      // => “Giorno libero”
          _muscleGroups = null;
          _loading = false;
        });
        return;
      }
    }

    // Precarica i dettagli degli esercizi usati nella routine (cache locale)
    final ids = <int>{};
    for (final day in full.days) {
      for (final e in day.exercises) {
        ids.add(e.exerciseId);
      }
    }
    for (final id in ids) {
      final ex = await _exRepo.getById(id);
      if (ex != null) {
        _exerciseCache[id] = ex;
      }
    }

    // Giorni effettivi da usare per decidere se è "giorno libero" o no:
    // - CUSTOM -> prendo dayIndex dai giorni della routine (DB)
    // - NON-CUSTOM -> prendo i giorni scelti e salvati dall'utente (prefs)
    final favDaysFromPrefs = await _repo.getFavouriteDays(); // può essere null/vuoto
    final isCustom = full.workoutRoutine.isCustom;
    final List<int> planDays = isCustom
        ? full.days.map((d) => d.dayIndex % 7).toList()
        : (favDaysFromPrefs ?? const <int>[]).map((d) => d % 7).toList();

    debugPrint('isCustom=${full.workoutRoutine.isCustom} planDays=$planDays weekdayWanted=${widget.day != null ? (widget.day!.weekday + 6) % 7 : widget.weekday}');

    // Se esiste un piano manuale per questo giorno, ha priorità
    RoutineDay? selected;
    Set<String>? muscleGroups;

    if (widget.day != null) {
      final plan = await _repo.getCalendarPlanFor(widget.day!);
      if (plan != null) {
        final dayIdx = (plan['dayIndex'] as int) % 7;
        final groups = (plan['groups'] as List<String>?)?.toSet();

        if(groups != null && groups.isEmpty){
          if(!mounted) return;
          setState(() {
            _full = full;
            _selectedDay = null;      // => “Giorno libero”
            _muscleGroups = null;
            _loading = false;
          });
          return;
        }

        muscleGroups = groups;
        try {
          selected = full.days.firstWhere((d) => (d.dayIndex % 7) == dayIdx);
        } catch (_) {
          selected = null;
        }
      }
    }

    // fallback: selezione standard
    selected ??= _pickSelectedDay(full, planDays);

    if (!mounted) return;
    setState(() {
      _full = full;
      _selectedDay = selected;         // <-- FIX: uso il selected calcolato sopra
      _muscleGroups = muscleGroups;    // <-- salvo i gruppi forzati (può essere null)
      _loading = false;
    });

    _plannedByExerciseId.clear();
    for(final d in full.days){
      for(final e in d.exercises){
        _plannedByExerciseId[e.exerciseId] = e;
      }
    }

    // Se arrivo dal calendario (giorno specifico), carico extra
    if (widget.weekday != null) {
      await _loadExtraExercises();        // catalogo EXTRA per la bottom sheet
      await _loadPlannedExtraExercises(); // EXTRA pianificati per quel giorno
    }
  }

  Future<void> _loadExtraExercises() async {
    final extra = await _exRepo.loadByMuscleGroup('EXTRA');
    if(!mounted) return;
    setState(() {
      _listExtra = extra;
    });
  }

  Future<void> _loadPlannedExtraExercises() async {
    if(widget.day == null) return;
    final extraPlanned = await _repo.loadPlannedExtraForDay(widget.day!);
    if(!mounted) return;
    setState(() {
      _extraExercises.clear();
      _extraExercises.addAll(extraPlanned);
    });
  }

  Future<List<int>?> _askTrainingDays({required int minRequired, List<int>? initialDays}) async {
    final labels = const [
      'Lunedì',
      'Martedì',
      'Mercoledì',
      'Giovedì',
      'Venerdì',
      'Sabato',
      'Domenica'
    ];
    final selected = initialDays != null ? initialDays.map((d) => d % 7).toSet() : <int>{};

    return showDialog<List<int>>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setS) {
            final canConfirm = selected.length >= minRequired;
            return AlertDialog(
              backgroundColor: Theme.of(ctx).scaffoldBackgroundColor,
              title: const Text('Scegli i giorni di allenamento', style: TextStyle(color: Colors.white)),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(7, (i) {
                    return CheckboxListTile(
                      value: selected.contains(i),
                      onChanged: (v) => setS(() {
                        if (v == true) {
                          selected.add(i);
                        } else {
                          selected.remove(i);
                        }
                      }),
                      title: Text(labels[i], style: TextStyle(color: Colors.white)),
                      controlAffinity: ListTileControlAffinity.leading,
                    );
                  }),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: const Text('ANNULLA',
                      style: TextStyle(color: Colors.redAccent)),
                ),
                FilledButton(
                  onPressed: canConfirm
                      ? () => Navigator.pop(ctx, selected.toList()..sort())
                      : null,
                  child: Text('CONFERMA (${selected.length}/$minRequired)'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<DateTime?> _pickDate() async {
    return await Navigator.push<DateTime>(
      context,
      MaterialPageRoute(
        builder: (_) => const RoutineScreen(pickMode: true),
      ),
    );
  }

  // 1) Sposta l’intero allenamento (tutti i gruppi) su un altro giorno
  Future<void> _onMoveWholeWorkout() async {
    if (_selectedDay == null || widget.day == null || _routine == null) return;

    final fromDay = widget.day!;

    // Non modifico un giorno già passato
    final now = DateTime.now();
    final todayKey = DateTime(now.year, now.month, now.day);
    if (fromDay.isBefore(todayKey)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non puoi spostare un allenamento passato.')),
      );
      return;
    }

    // 1) chiedi la nuova data
    final newDate = await _pickDate();
    if (newDate == null || !mounted) return;

    // La destinazione deve essere oggi o futura
    final newKey = DateTime(newDate.year, newDate.month, newDate.day);
    if (newKey.isBefore(todayKey)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Non puoi spostare un allenamento in una data passata.'),
        ),
      );
      return;
    }

    final routineId = _routine!.id!;

    // --- ORIGINE: che "programma" sto spostando? ---
    final planFrom = await _repo.getCalendarPlanFor(fromDay);
    int fromIndex;
    List<String>? fromGroups;

    if (planFrom != null) {
      fromIndex = (planFrom['dayIndex'] as int);
      fromGroups = (planFrom['groups'] as List<String>?);
    } else {
      // nessun override → uso il giorno di routine selezionato
      fromIndex = _selectedDay!.dayIndex % 7;
      fromGroups = null; // tutti i gruppi
    }

    // --- DESTINAZIONE: ha un programma? ---
    final destSkipped = await _repo.isSkipped(newDate);
    final destPlan = await _repo.getCalendarPlanFor(newDate);

    int? destIndex;
    List<String>? destGroups;

    if (!destSkipped) {
      if (destPlan != null) {
        // ha già un override esplicito
        destIndex = (destPlan['dayIndex'] as int);
        destGroups = (destPlan['groups'] as List<String>?);
      } else if (_full != null) {
        // nessun override → prendo il programma “di base” per quella data
        final favDaysFromPrefs = await _repo.getFavouriteDays();
        final isCustom = _full!.workoutRoutine.isCustom;
        final List<int> planDays = isCustom
            ? _full!.days.map((d) => d.dayIndex % 7).toList()
            : (favDaysFromPrefs ?? const <int>[]).map((d) => d % 7).toList();

        final destDay = _pickDayForDate(_full!, planDays, newDate);
        if (destDay != null) {
          destIndex = destDay.dayIndex % 7;
          destGroups = null; // tutti i gruppi di quel giorno
        }
      }
    }

    final destinationHasProgram = destIndex != null;

    if (!destinationHasProgram) {
      // Caso A: destinazione senza allenamento → comportamento attuale (solo sposta)

      // pulizia stato sulla destinazione
      await _repo.removeSkipFor(newDate);
      await _repo.removeCalendarPlan(newDate);

      // origine diventa "saltata"
      await _repo.addSkipFor(fromDay, routineId: routineId);

      // destinazione prende il programma dell’origine
      await _repo.upsertCalendarPlan(
        date: newDate,
        routineId: routineId,
        dayIndex: fromIndex,
        groups: fromGroups,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
      return;
    }

    // Caso B: destinazione ha già allenamento → SCAMBIO completo (Avviso B)

    final ddFrom =
        '${fromDay.day.toString().padLeft(2, '0')}/${fromDay.month.toString().padLeft(2, '0')}/${fromDay.year}';
    final ddTo =
        '${newDate.day.toString().padLeft(2, '0')}/${newDate.month.toString().padLeft(2, '0')}/${newDate.year}';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).scaffoldBackgroundColor,
        title: const Text(
          'Conferma spostamento',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Stai spostando l\'allenamento del $ddFrom al $ddTo.\n\n'
              'Entrambi i giorni hanno già un programma: procedendo i due allenamenti '
              'si scambieranno completamente.\n\n'
              'Vuoi continuare?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Annulla',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Conferma'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    // pulisco override/skip su entrambe le date
    await _repo.removeSkipFor(fromDay);
    await _repo.removeCalendarPlan(fromDay);
    await _repo.removeSkipFor(newDate);
    await _repo.removeCalendarPlan(newDate);

    // fromDay prende il programma che prima era su newDate
    await _repo.upsertCalendarPlan(
      date: fromDay,
      routineId: routineId,
      dayIndex: destIndex!,
      groups: destGroups,
    );

    // newDate prende il programma che prima era su fromDay
    await _repo.upsertCalendarPlan(
      date: newDate,
      routineId: routineId,
      dayIndex: fromIndex,
      groups: fromGroups,
    );

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  // 2) Sposta SOLO alcuni gruppi (presenti nel giorno corrente)
  Future<void> _onMoveGroups() async {
    if (_selectedDay == null || widget.day == null || _routine == null) return;

    final fromDay = widget.day!;
    final now = DateTime.now();
    final todayKey = DateTime(now.year, now.month, now.day);
    if (fromDay.isBefore(todayKey)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non puoi modificare un allenamento già svolto.')),
      );
      return;
    }

    // gruppi presenti nel giorno corrente (già filtrati da _muscleGroups se c’è)
    final allGroups =
    _selectedDay!.exercises.map((e) => e.muscleGroup).toSet();
    final groupsInDay = _muscleGroups ?? allGroups;
    if (groupsInDay.isEmpty) return;

    // Gruppi che hanno già almeno un log oggi → NON spostabili
    final loggedGroups =
    await _summaryRepo.loadLoggedGroupsForDay(widget.day!);

    // Dialog multi-selezione gruppi
    final picked = await showDialog<Set<String>>(
      context: context,
      builder: (ctx) {
        final sel = <String>{};
        return StatefulBuilder(
          builder: (ctx, setS) {
            return AlertDialog(
              backgroundColor: Theme.of(ctx).scaffoldBackgroundColor,
              title: const Text(
                'Sposta gruppi',
                style: TextStyle(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: groupsInDay.map((g) {
                  final isDisabled = loggedGroups.contains(g);
                  return CheckboxListTile(
                    value: sel.contains(g),
                    onChanged: isDisabled
                        ? null
                        : (v) => setS(() {
                      if (v == true) {
                        sel.add(g);
                      } else {
                        sel.remove(g);
                      }
                    }),
                    title: Text(
                      g.toUpperCase(),
                      style: TextStyle(
                        color: isDisabled ? Colors.white38 : Colors.white,
                        fontWeight:
                        isDisabled ? FontWeight.w300 : FontWeight.w600,
                      ),
                    ),
                    subtitle: isDisabled
                        ? const Text(
                      'Gruppo non selezionabile: gruppo già completato/in esecuzione',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 12,
                      ),
                    )
                        : null,
                    controlAffinity: ListTileControlAffinity.leading,
                  );
                }).toList(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: const Text(
                    'ANNULLA',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
                FilledButton(
                  onPressed:
                  sel.isEmpty ? null : () => Navigator.pop(ctx, sel),
                  child: const Text('SPOSTA'),
                ),
              ],
            );
          },
        );
      },
    );

    if (picked == null || picked.isEmpty || !mounted) return;

    // Nuova data
    final newDate = await _pickDate();
    if (newDate == null || !mounted) return;
    final newDateKey = DateTime(newDate.year, newDate.month, newDate.day);
    if (newDateKey.isBefore(todayKey)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Non puoi spostare gruppi in una data passata.'),
        ),
      );
      return;
    }

    final monday0Src = _selectedDay!.dayIndex % 7;

    // --- Destinazione: controlla se ha già un programma ---
    final destinationPlan = await _repo.getCalendarPlanFor(newDate);
    final destinationSkipped = await _repo.isSkipped(newDate);
    final destinationDefaultPlan = await _repo.getPlannedForDate(newDate);

    final destinationHasProgram = (!destinationSkipped) &&
        (destinationPlan != null || destinationDefaultPlan.isNotEmpty);

    // Avviso C: destinazione con allenamento → conferma
    if (destinationHasProgram) {
      final ddFrom =
          '${fromDay.day.toString().padLeft(2, '0')}/${fromDay.month.toString().padLeft(2, '0')}/${fromDay.year}';
      final ddTo =
          '${newDate.day.toString().padLeft(2, '0')}/${newDate.month.toString().padLeft(2, '0')}/${newDate.year}';
      final groupsLabel = picked.map((g) => g.toUpperCase()).join(', ');

      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(ctx).scaffoldBackgroundColor,
          title: const Text(
            'Conferma spostamento gruppi',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Stai spostando i gruppi:\n'
                '• $groupsLabel\n\n'
                'dal $ddFrom al $ddTo.\n\n'
                'Il giorno di destinazione ha già un allenamento: i gruppi selezionati '
                'verranno rimossi dal $ddFrom e aggiunti al $ddTo insieme al programma già presente.\n\n'
                'Vuoi continuare?',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(
                'Annulla',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Conferma'),
            ),
          ],
        ),
      );

      if (confirm != true || !mounted) return;
    }

    // 1) Sorgente: togli i picked dai gruppi visibili
    final remaining = groupsInDay.difference(picked);
    await _repo.upsertCalendarPlan(
      date: widget.day!,
      routineId: _routine!.id!,
      dayIndex: monday0Src,
      groups: remaining.toList(), // se empty => giorno libero
    );

    // 2) Destinazione
    if (!destinationHasProgram) {
      // giorno davvero vuoto → i gruppi spostati sono il programma del giorno
      await _repo.upsertCalendarPlan(
        date: newDate,
        routineId: _routine!.id!,
        dayIndex: monday0Src,
        groups: picked.toList(),
      );
    } else {
      // giorno con allenamento → aggiungo gli esercizi dei gruppi spostati
      final exercisesToMove = _selectedDay!.exercises
          .where((e) => picked.contains(e.muscleGroup))
          .toList();

      for (final ex in exercisesToMove) {
        await _repo.insertPlannedExtraForDay(
          day: newDate,
          exerciseId: ex.exerciseId,
        );
      }
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  // 3) Ripristina il giorno (togli override)
  Future<void> _onResetOverride() async {
    if (widget.day == null) return;
    await _repo.removeCalendarPlan(widget.day!);
    await _repo.removeSkipFor(widget.day!);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = (widget.day == null)
        ? null
        : '${widget.day!.day.toString().padLeft(2, '0')}/'
        '${widget.day!.month.toString().padLeft(2, '0')}/'
        '${widget.day!.year}';

    return Scaffold(
      appBar: AppBar(
        title: Text(_routine?.name ?? (widget.day != null ? 'Giorno Libero' : 'Scheda')),
        actions: [
          IconButton(
            tooltip: (_routine?.isFavourite ?? false)
                ? 'Modifica giorni preferiti'
                : 'Imposta come preferita',
            onPressed: _loading || _routine == null || _openedFromCalendar
                ? null
                : () async {
              setState(() => _loading = true);
              try {
                final r = _routine!;
                final isFav = r.isFavourite;

                // Se è una scheda CUSTOM → toggle semplice (non ha giorni fissi)
                if (r.isCustom) {
                  await _repo.setFavouriteRoutine(isFav ? null : r.id!);
                  await _load();
                  return;
                }

                // NON-CUSTOM → apri dialog con giorni già scelti (se esistono)
                final full = await _repo.getFull(r.id!);
                final minDays = full?.days.length ?? 1;

                List<int>? initialDays;
                if (isFav) {
                  // giorni salvati: Monday=0..Sunday=6
                  initialDays = await _repo.getFavouriteDays();
                }

                final daysMonday0 = await _askTrainingDays(
                  minRequired: minDays,
                  initialDays: initialDays,
                );

                // Premuto ANNULLA
                if (!mounted || daysMonday0 == null) {
                  setState(() => _loading = false);
                  return;
                }

                // Salva/aggiorna routine preferita con i nuovi giorni
                await _repo.setFavouriteRoutine(r.id!, days: daysMonday0);
                await _load();
              } finally {
                if (mounted) setState(() => _loading = false);
              }
            },
            icon: Icon(
              _routine?.isFavourite ?? false
                  ? Icons.favorite
                  : Icons.favorite_border,
            ),
          ),
          if (_openedFromCalendar) ...[
            Theme(
              data: Theme.of(context).copyWith(
                popupMenuTheme: PopupMenuThemeData(
                  color: const Color(0xFF2A2925),
                  textStyle: const TextStyle(
                    color: Color(0xFFFFF5DD),
                    fontSize: 16,
                  ),
                ),
              ),
              child: PopupMenuButton<String>(
                icon: const Icon(
                    Icons.more_vert,
                    color: Colors.black,
                    size: 25
                ),
                onSelected: (value) async {
                  switch (value) {
                    case 'move_day':
                      await _onMoveWholeWorkout();
                      break;
                    case 'move_groups':
                      await _onMoveGroups();
                      break;
                    case 'reset_override':
                      await _onResetOverride();
                      break;
                  }
                },
                itemBuilder: (ctx) {
                  return <PopupMenuEntry<String>>[
                    const PopupMenuItem<String>(
                      value: 'move_day',
                      child: Text('Sposta allenamento', style: TextStyle(color: Color(0xFFF5F1D0))),
                    ),
                    const PopupMenuItem<String>(
                      value: 'move_groups',
                      child: Text('Sposta uno o più gruppi muscolari', style: TextStyle(color: Color(0xFFF5F1D0))),
                    ),
                    if (_muscleGroups != null) const PopupMenuDivider(),
                    if (_muscleGroups != null)
                      const PopupMenuItem(
                        value: 'reset_override',
                        child: Text('Ripristina programma del giorno', style: TextStyle(color: Color(0xFFF5F1D0))),
                      ),
                  ];
                },
              ),
            )
          ],
          if (_routine?.isCustom == true && !_openedFromCalendar) ...[
            IconButton(
              tooltip: 'Modifica scheda',
              icon: const Icon(Icons.edit),
              color: Colors.black,
              iconSize: 20,
              visualDensity: VisualDensity.compact,
              onPressed: () async {
                if (_full == null) return;
                final updated = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddRoutineScreen(
                      title: 'Modifica Scheda',
                      initialFull: _full!,
                      exerciseCache: _exerciseCache,
                      onSaveFinal: (WorkoutRoutine r, List<RoutineDay> days) async {
                        final toUpdate = r.copyWith(
                          id: _routine!.id,
                          isCustom: true,
                        );
                        await _repo.updateRoutine(workoutRoutine: toUpdate, days: days);
                      },
                    ),
                  ),
                );
                if (updated == true && context.mounted) {
                  await _load();
                  Navigator.pop(context, true); // chiude sheet -> ricarica lista
                }
              },
            ),
            IconButton(
              tooltip: 'Elimina scheda',
              icon: const Icon(Icons.delete),
              iconSize: 20,
              color: Colors.black,
              visualDensity: VisualDensity.compact,
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Elimina scheda'),
                    content: const Text('Sei sicuro di voler eliminare la scheda?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Annulla'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Elimina'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  if (_routine?.id != null) {
                    await _repo.deleteRoutine(_routine!.id!);
                  }
                  if (context.mounted) Navigator.pop(context, true);
                }
              },
            ),
          ],
        ],
      ),
      body: _buildBody(dateLabel),
      floatingActionButton: widget.weekday != null
          ? FloatingActionButton(
        backgroundColor: Theme.of(context).primaryColor,
        child: const Icon(Icons.add, color: Colors.black),
        onPressed: () async {
          if (_listExtra.isEmpty) {
            _listExtra = await _exRepo.loadByMuscleGroup('extra');
          }

          ImageProvider? avatarProvider(Exercise ex) {
            final path = ex.imageUri;
            if (path == null || path.isEmpty) return null;
            if (path.startsWith('assets/')) return AssetImage(path);
            return FileImage(File(path));
          }

          final Exercise? picked = await showModalBottomSheet<Exercise>(
            context: context,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            builder: (ctx) => SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Chiudi',
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        const SizedBox(width: 4),
                        Text('Scegli un esercizio extra',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const Divider(height: 0),
                  Flexible(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shrinkWrap: true,
                      itemCount: _listExtra.length,
                      separatorBuilder: (_, __) => const Divider(height: 0),
                      itemBuilder: (_, i) {
                        final ex = _listExtra[i];
                        return ListTile(
                          leading: CircleAvatar(
                            radius: 24,
                            foregroundImage: avatarProvider(ex),
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .surfaceVariant
                                .withOpacity(.5),
                          ),
                          title: Text(ex.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                          trailing: Icon(Icons.chevron_right,
                              color: Theme.of(context).primaryColor),
                          onTap: () => Navigator.pop(ctx, ex),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );

          if (!mounted || picked == null) return;

          final already = _extraExercises.any((ex) => ex.id == picked.id);
          if (!already) {
            setState(() {
              _extraExercises.add(picked);
            });
          }

          if (widget.day != null && picked.id != null) {
            await _repo.insertPlannedExtraForDay(
                day: widget.day!, exerciseId: picked.id!);
            await _loadPlannedExtraExercises();
            if (!mounted) return;
          }

          await _openExDetailsSheet(picked, plannedSets: 0, isExtra: true);
          if (!mounted) return;
          setState(() {});
        },
      )
          : null,
    );
  }

  Widget _buildBody(String? dateLabel) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Se arrivo dal calendario, mostro solo il giorno richiesto (o “Giorno libero”)
    if (widget.weekday != null) {
      if (_selectedDay == null) {
        return _extraExercises.isNotEmpty
            ? DayProgramView(
          day: _placeholderDay(),
          dateLabel: dateLabel,
          exerciseCache: <int, Exercise>{},
          extraExercises: _extraExercises,
          plannedByExerciseId: _plannedByExerciseId,
          onTapExercise: (ex, {int? plannedSets, bool isExtra = false}) =>
              _openExDetailsSheet(ex,
                  plannedSets: plannedSets, isExtra: isExtra),
        )
            : FreeDayView(dateLabel: dateLabel);
      }

      String? weekdayLabel;
      if(widget.day != null) {
        const names = [
          'Lunedì',
          'Martedì',
          'Mercoledì',
          'Giovedì',
          'Venerdì',
          'Sabato',
          'Domenica'
        ];
        final monday0 = (widget.day!.weekday + 6) % 7;
        weekdayLabel = names[monday0];
      }

      return DayProgramView(
        day: _selectedDay!,
        dateLabel: dateLabel,
        exerciseCache: _exerciseCache,
        extraExercises: _extraExercises,
        plannedByExerciseId: _plannedByExerciseId,
        includedGroups: _muscleGroups,
        dayTitleOverride: weekdayLabel,
        onTapExercise: (ex, {int? plannedSets, bool isExtra = false}) =>
            _openExDetailsSheet(ex,
                plannedSets: plannedSets, isExtra: isExtra),
      );
    }

    if (_full == null) {
      return const Center(child: Text('Scheda non trovata'));
    }

    // Apertura “normale” → lista completa giorni
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: _days.length,
        itemBuilder: (_, i) {
          final day = _days[i];
          return DaySection(
            index: i,
            day: day,
            exerciseCache: _exerciseCache,
            onTapExercise: (exercise, {int? plannedSets}) =>
                _openExDetailsSheet(exercise, plannedSets: plannedSets),
          );
        },
      ),
    );
  }

  RoutineDay _placeholderDay() => RoutineDay(
    id: -1,
    routineId: widget.routineId,
    dayIndex: 0,
    title: '',
    exercises: const [],
  );

  Future<void> _openExDetailsSheet(Exercise exercise,
      {int? plannedSets, bool isExtra = false}) async {
    final ExerciseSessionConfig? config = (widget.day != null)
        ? ExerciseSessionConfig(
        date: widget.day!, sets: plannedSets, restSec: exercise.recovery, isExtra: isExtra)
        : null;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => ExerciseDetailsSheet(
        exercise: exercise,
        repo: _exRepo,
        sessionRepo: ExerciseSessionRepository(),
        sessionConfig: config,
        showEditActions: false,
        onSessionSaved: (result) async {
          if (!mounted) return;
          final stats = context.read<StatsProvider>();
          await stats.loadTodayStats(force: true);
          await stats.loadLast10DaysDistances(days: 10);
          await stats.loadLast10DaysDurations(days: 10);
          await stats.loadLast10DaysCalories(days: 10);
        },
      ),
    );

    if (saved == true && mounted) {
      setState(() {});
    }
  }
}



