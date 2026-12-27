import 'package:fl_fitallin/screens/workout/day_summary_sheet.dart';
import 'package:fl_fitallin/screens/workout/workout_routine_detail_screen.dart';
import 'package:fl_fitallin/screens/workout/historic_day_screen.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../../services/repository/workout_repository.dart';
import '../../services/repository/workout_summary_repository.dart';

class RoutineScreen extends StatefulWidget {
  const RoutineScreen({
    super.key,
    this.pickMode = false,
  });

  // Se true, il calendario lavora da "picker": al tap su un giorno fa pop(date)
  final bool pickMode;

  @override
  State<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends State<RoutineScreen> {
  final _repo = WorkoutRepository();
  final _summaryRepo = WorkoutSummaryRepository();
  late DateTime _focused;
  DateTime? _selected;
  Set<DateTime> _daysWithPlan = {};
  Set<DateTime> _daysCompleted = {};

  DateTime _key(DateTime d) => DateTime(d.year, d.month, d.day);
  bool _hasPlan(DateTime day) => _daysWithPlan.contains(_key(day));
  bool _isCompleted(DateTime day) => _daysCompleted.contains(_key(day));

  @override
  void initState() {
    super.initState();
    _focused = DateTime.now();
    _loadMonth(_focused);
  }

  Future<void> _loadMonth(DateTime month) async {
    final favId = await _repo.getFavouriteId();
    final favSince = await _repo.getFavouriteSince();
    final chosenDays = await _repo.getFavouriteDays();

    final Set<DateTime> markers = {};
    final Set<DateTime> completed = {};

    final firstOfMonth = DateTime(month.year, month.month, 1);
    final lastOfMonth = DateTime(month.year, month.month + 1, 0);

    // Se NON c'è scheda preferita → mantieni comportamento attuale:
    // niente marker basati sui log, giorni considerati "liberi".
    if (favId != null) {
      final full = await _repo.getFull(favId);
      if (full != null) {
        final weekdayIndexes = (chosenDays != null && chosenDays.isNotEmpty)
            ? chosenDays.toSet()
            : full.days.map((d) => d.dayIndex).toSet();

        final cut = (favSince == null)
            ? null
            : DateTime(favSince.year, favSince.month, favSince.day);

        // 1) Giorni programmati (solo da favSince in poi)
        for (int i = 0; i < lastOfMonth.day; i++) {
          final day = DateTime(month.year, month.month, i + 1);
          if (cut != null && day.isBefore(cut)) continue;
          final monday0 = (day.weekday + 6) % 7;
          if (weekdayIndexes.contains(monday0)) {
            markers.add(_key(day));
          }
        }

        // 2) Override manuali / skip (sempre solo da favSince in poi)
        final manual =
        await _repo.loadManualPlanDaysInRange(firstOfMonth, lastOfMonth);
        for (final day in manual) {
          if (cut != null && day.isBefore(cut)) continue;
          final plan = await _repo.getCalendarPlanFor(day);
          if (plan == null) continue;

          final groups = plan['groups'] as List<String>?;
          if (groups != null && groups.isEmpty) {
            markers.remove(_key(day)); // manuale vuoto => giorno libero
          } else {
            markers.add(_key(day)); // manuale con gruppi => ha piano
          }
        }

        final skipped =
        await _repo.loadSkippedDaysInRange(firstOfMonth, lastOfMonth);
        for (final d in skipped) {
          if (cut != null && d.isBefore(cut)) continue;
          markers.remove(_key(d));
        }

        // 3) Completed per i giorni da favSince in poi → logica forte attuale
        final daysToCheck = markers.toList();
        final results = await Future.wait(daysToCheck.map((d) async {
          final done = await _summaryRepo.isDayCompleted(d, _repo);
          return (d, done);
        }));
        for (final r in results) {
          if (r.$2) completed.add(_key(r.$1));
        }

        // 4) Giorni prima di favSince → usa SOLO log normali come "allenamento fatto"
        if (cut != null) {
          final historyDays = await _summaryRepo
              .loadDaysWithNonExtraLogsInRange(firstOfMonth, lastOfMonth);
          for (final d in historyDays) {
            if (d.isBefore(cut)) {
              final dk = _key(d);
              markers.add(dk); // c'è allenamento
              completed.add(dk); // e lo consideriamo completato
            }
          }
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _daysWithPlan = markers;
      _daysCompleted = completed;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.pickMode ? 'Scegli giorno' : 'Calendario'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: OrientationBuilder(
          builder: (context, orientation) {
            final isLandscape = orientation == Orientation.landscape;

            if (!isLandscape) {
              // 📱 VERTICALE: layout originale
              return Column(
                children: [
                  Expanded(
                    child: Card(
                      margin: const EdgeInsets.all(12),
                      color: Colors.black.withOpacity(0.05),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: _buildCalendar(context),
                    ),
                  ),
                  if (!widget.pickMode)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: _InfoChip(
                        date: (_selected ?? _focused),
                        hasPlan: _hasPlan(_selected ?? _focused),
                        isCompleted: _isCompleted(_selected ?? _focused),
                        onTap: () => _openDaySummary(_selected ?? _focused),
                      ),
                    ),
                ],
              );
            } else {
              // 📺 ORIZZONTALE: rendi tutto scrollabile per evitare overflow
              return LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Column(
                        children: [
                          Card(
                            margin: const EdgeInsets.all(12),
                            color: Colors.black.withOpacity(0.05),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: _buildCalendar(context),
                          ),
                          if (!widget.pickMode)
                            Padding(
                              padding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              child: _InfoChip(
                                date: (_selected ?? _focused),
                                hasPlan: _hasPlan(_selected ?? _focused),
                                isCompleted: _isCompleted(_selected ?? _focused),
                                onTap: () =>
                                    _openDaySummary(_selected ?? _focused),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildCalendar(BuildContext context) {
    return TableCalendar<void>(
      locale: 'it_IT',
      firstDay: DateTime.utc(2023, 1, 1),
      lastDay: DateTime.utc(2031, 12, 31),
      focusedDay: _focused,
      headerStyle: HeaderStyle(
        formatButtonVisible: false,
        titleCentered: true,
        titleTextFormatter: (date, locale) {
          final formatted = DateFormat.yMMMM(locale).format(date);
          return formatted.toUpperCase();
        },
        titleTextStyle: Theme.of(context).textTheme.titleLarge!.copyWith(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).primaryColor,
        ),
        leftChevronIcon:
        const Icon(Icons.chevron_left, color: Colors.white),
        rightChevronIcon:
        const Icon(Icons.chevron_right, color: Colors.white),
      ),
      calendarStyle: CalendarStyle(
        todayDecoration: const BoxDecoration(
          color: Colors.redAccent,
          shape: BoxShape.circle,
        ),
        selectedDecoration: BoxDecoration(
          color: Theme.of(context).primaryColor,
          shape: BoxShape.circle,
        ),
        outsideDaysVisible: false,
        weekendTextStyle: Theme.of(context)
            .textTheme
            .bodyMedium!
            .copyWith(color: Colors.white70),
        defaultTextStyle: Theme.of(context)
            .textTheme
            .bodyMedium!
            .copyWith(color: Colors.white),
        // opzionale: puoi anche ridurre la rowHeight per landscape
        // rowHeight: 36,
      ),
      startingDayOfWeek: StartingDayOfWeek.monday,
      daysOfWeekStyle: DaysOfWeekStyle(
        weekdayStyle: Theme.of(context)
            .textTheme
            .bodySmall!
            .copyWith(color: Colors.white70),
        weekendStyle: Theme.of(context)
            .textTheme
            .bodySmall!
            .copyWith(color: Colors.white70),
        dowTextFormatter: (date, locale) {
          final weekday = DateFormat.E(locale).format(date);
          return weekday.toUpperCase();
        },
      ),
      selectedDayPredicate: (d) => isSameDay(_selected, d),
      onDaySelected: (selected, focused) {
        setState(() {
          _selected = selected;
          _focused = focused;
        });
        if (widget.pickMode) {
          Navigator.pop<DateTime>(context, selected);
        } else {
          _openDayDetail(selected);
        }
      },
      onPageChanged: (focused) {
        _focused = focused;
        _loadMonth(focused);
      },
      calendarBuilders: CalendarBuilders(
        markerBuilder: (context, day, _) {
          if (_hasPlan(day)) {
            final done = _isCompleted(day);
            return Positioned(
              bottom: 4,
              child: Icon(
                done
                    ? Icons.check_circle_outline_outlined
                    : Icons.fitness_center,
                size: 14,
                color:
                done ? Colors.greenAccent : Colors.yellowAccent,
              ),
            );
          }
          return null;
        },
      ),
    );
  }

  Future<void> _openDayDetail(DateTime selected) async {
    final favId = await _repo.getFavouriteId();
    final favSince = await _repo.getFavouriteSince();

    // Se non c'è scheda preferita → comportamento attuale
    if (favId == null) {
      final routineId = -1;
      final monday0 = (selected.weekday + 6) % 7;
      final wasCompleted = _isCompleted(selected);

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WorkoutRoutineDetailScreen(
            routineId: routineId,
            weekday: monday0,
            day: selected,
          ),
        ),
      );
      await _loadMonth(_focused);
      final nowIsCompleted = _isCompleted(selected);
      if (!wasCompleted && nowIsCompleted && mounted) {
        _showCongratsDialog(selected);
      }
      return;
    }

    // C'è una scheda preferita
    final cut = (favSince == null)
        ? null
        : DateTime(favSince.year, favSince.month, favSince.day);

    if (cut != null && selected.isBefore(cut)) {
      // Giorno precedente all'introduzione della scheda preferita
      final hasLogs = await _summaryRepo.hasNonExtraLogs(selected);

      if (hasLogs) {
        //  come prima: mostra lo storico
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => HistoricDayScreen(day: selected),
          ),
        );
      } else {
        //  NESSUN LOG → giorno libero SENZA FAB
        // Usiamo comunque la schermata storica che mostrerà
        // "Nessuna attività registrata in questo giorno"
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => HistoricDayScreen(day: selected),
          ),
        );
      }
      return;
    }

    // Giorni da favSince in poi → logica normale con routine
    final routineId = favId;
    final monday0 = (selected.weekday + 6) % 7;
    final wasCompleted = _isCompleted(selected);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkoutRoutineDetailScreen(
          routineId: routineId,
          weekday: monday0,
          day: selected,
        ),
      ),
    );
    await _loadMonth(_focused);
    final nowIsCompleted = _isCompleted(selected);
    if (!wasCompleted && nowIsCompleted && mounted) {
      _showCongratsDialog(selected);
    }
  }

  void _openDaySummary(DateTime selected) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => DaySummaryBottomSheet(
        initialDay: selected,
        repo: WorkoutSummaryRepository(),
      ),
    );
  }

  void _showCongratsDialog(DateTime selected) {
    final dd =
        '${selected.day.toString().padLeft(2, '0')}/${selected.month.toString().padLeft(2, '0')}/${selected.year}';
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Row(
          children: const [
            Icon(Icons.check_circle_outline, color: Colors.greenAccent),
            SizedBox(width: 10),
            Expanded(
              child: Text('Allenamento completato',
                  style: TextStyle(color: Colors.white)),
            )
          ],
        ),
        content:
        Text('Hai completato tutti gli esercizi previsti per il $dd. Ben fatto!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK',
                style: TextStyle(color: Theme.of(context).primaryColor)),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.date,
    required this.hasPlan,
    required this.isCompleted,
    required this.onTap,
  });

  final DateTime date;
  final bool hasPlan;
  final bool isCompleted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dd =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(.8),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(
              isCompleted
                  ? Icons.check_circle_outline
                  : (hasPlan ? Icons.fitness_center : Icons.event_busy),
              color: Theme.of(context).primaryColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isCompleted
                    ? 'Allenamento completato · $dd'
                    : (hasPlan
                    ? 'Allenamento previsto · $dd'
                    : 'Giorno libero · $dd'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}