import 'package:fl_fitallin/models/daily_summary.dart';
import 'package:flutter/material.dart';
import '../../services/met_service.dart';
import '../../services/repository/workout_summary_repository.dart';
import '../../util/met.dart';
import '../../util/time_format.dart';


class DaySummaryBottomSheet extends StatefulWidget {
  const DaySummaryBottomSheet({
    super.key,
    required this.initialDay,
    required this.repo,
  });

  final DateTime initialDay;
  final WorkoutSummaryRepository repo;

  @override
  State<DaySummaryBottomSheet> createState() => _DaySummaryBottomSheetState();
}

class _DaySummaryBottomSheetState extends State<DaySummaryBottomSheet> {
  late DateTime _day;
  DailySummary? _data;
  bool _loading = true;
  DateTime? _prevDay;
  DateTime? _nextDay;
  DailyMet? _met;


  @override
  void initState() {
    super.initState();
    _day = DateTime(widget.initialDay.year, widget.initialDay.month, widget.initialDay.day);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final d = await widget.repo.loadDailySummary(_day);
    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);
    final prev = _day.subtract(const Duration(days: 1));
    final next =_day.add(const Duration(days:1));
    final met = await computeDailyMetFromSummary(summaryRepo: widget.repo, day: _day);
    if (!mounted) return;
    setState(() {
      _data = d;
      _prevDay = prev;
      _nextDay = next.isAfter(todayKey) ? null : next;
      _met = met;
      _loading = false;
    });
  }

  void _goPrev() {
    if (_prevDay == null) return;
    setState(() => _day = _prevDay!);
    _load();
  }

  void _goNext() {
    if (_nextDay == null) return;
    setState(() => _day = _nextDay!);
    _load();
  }

  @override
  Widget build(BuildContext context) {

    final maxHeight = MediaQuery.of(context).size.height * 0.9;
    return SafeArea(
      top: false,
      child: ConstrainedBox(constraints: BoxConstraints(maxHeight: maxHeight,),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: _loading
              ? const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()))
              : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header con data + frecce
              Row(
                children: [
                  IconButton(
                    onPressed: _prevDay == null ? null : _goPrev,
                    icon: Icon(Icons.chevron_left, color: Colors.white),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        fmtDate(_data!.date),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _nextDay == null ? null : _goNext,
                    icon: Icon(Icons.chevron_right, color: Colors.white.withOpacity(_nextDay != null ? 1 : .5)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _TotalsCard(data: _data!, met: _met),
              const SizedBox(height: 12),
              if (_data!.exercises.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Nessun dato registrato per questa giornata.',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ..._data!.exercises.map((e) => _ExerciseSummaryTile(item: e, day: _day, repo: widget.repo)),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.data, this.met});
  final DailySummary data;
  final DailyMet? met;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      _chip('Esercizi', '${data.exercisesCount}'),
      _chip("Tempo d'esecuzione", fmt(data.totalExecSec)),
      _chip('Tempo di riposo', fmt(data.totalRestSec)),
      _chip("Tempo d'allenamento", fmt(data.totalSec)),
      _chip('Distanza totale', '${data.totalDistanceKm?.toStringAsFixed(2).replaceAll('.', ',')} km'),
      if (met != null) ...[
        _chip('MET', met!.weightedMet.toStringAsFixed(2)),

      ]
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor.withOpacity(.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(.2)),
      ),
      child: DefaultTextStyle(style: Theme.of(context).textTheme.bodyMedium!, child: Wrap(spacing: 8, runSpacing: 8, children: chips)),
    );
  }

  static Widget _chip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.black.withOpacity(.12),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(value),
      ]),
    );
  }
}


class _ExerciseSummaryTile extends StatelessWidget {
  const _ExerciseSummaryTile({required this.item, required this.day, required this.repo});
  final DailyExerciseSummary item;
  final DateTime day;
  final WorkoutSummaryRepository repo;


  @override
  Widget build(BuildContext context) {

    final base = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        if (!item.isExtra)
          Text('Serie: ${item.sets} • Ripetizioni: ${item.reps} • Tempo di esecuzione: ${fmt(item.execSec)} • Recupero: ${fmt(item.restSec)} • Tempo totale: ${fmt(item.execSec + item.restSec)}')
        else
          Text('Durata: ${fmt(item.execSec)} • Recupero: ${fmt(item.restSec)}'
              '${item.steps != null ? ' • Passi: ${item.steps}' : ''}'
              '${item.distanceKm != null ? ' • Distanza: ${item.distanceKm!.toStringAsFixed(2).replaceAll('.', ',')} km' : ''}'),
      ],
    );

    if (!item.isExtra) {
      return _card(child: base);
    }

    // Extra → aggiungi lista sessioni
    return FutureBuilder(
      future: WorkoutSummaryRepository().loadExtraLogsFor(
        day: day,         // aggiungi date nel tuo DailyExerciseSummary se non c'è
        exerciseId: item.exerciseId,
      ),
      builder: (context, snap) {
        final sessions = snap.data ?? const [];
        return _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              base,
              if (sessions.isNotEmpty) ...[
                const SizedBox(height: 8),
                if(sessions.length == 1)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.schedule, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Durata: ${fmt(sessions.first.durationSeconds)}'
                                ' • Recupero: ${fmt(sessions.first.restSeconds)}'
                                '${(sessions.first.steps ?? 0) > 0 ? ' • Passi: ${sessions.first.steps}' : ''}'
                                '${(sessions.first.distanceKm ?? 0) > 0 ? ' • Distanza: ${sessions.first.distanceKm!.toStringAsFixed(2).replaceAll('.', ',')} km' : ''}'
                                '${sessions.first.createdAt != null ? ' • Registrata alle ${time(sessions.first.createdAt!)}' : ''}',
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ExpansionTile(
                    title: Text('Vedi sessioni', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
                    children: sessions.asMap().entries.map((entry) {
                      final i = entry.key + 1;
                      final s = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.schedule, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '$i° Sessione  • Durata: ${fmt(s.durationSeconds)}'
                                    ' • Recupero: ${fmt(s.restSeconds)}'
                                    '${(s.steps ?? 0) > 0 ? ' • Passi: ${s.steps}' : ''}'
                                    '${(s.distanceKm ?? 0) > 0 ? ' • Distanza: ${s.distanceKm!.toStringAsFixed(2).replaceAll('.', ',')} km' : ''}'
                                    '${s.createdAt != null ? ' • Registrata alle ${time(s.createdAt!)}' : ''}',
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  static Widget _card({required Widget child}) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white10, borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white24),
    ),
    child: child,
  );
}