import 'dart:math' as math show pow, log, ln10;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:fl_fitallin/util/time_format.dart';
import '../../providers/stats_provider.dart';
import '../../widgets/stats/bottom_sheet_stats.dart';

/// Punto temporale generico per i grafici
class TimePoint {
  final DateTime x;
  final double y;
  const TimePoint(this.x, this.y);
}

/// Widget principale delle statistiche allenamento (card + sheet)
class WorkoutStatsWidget extends StatefulWidget {
  const WorkoutStatsWidget({super.key});

  @override
  State<WorkoutStatsWidget> createState() => _WorkoutStatsWidgetState();
}

class _WorkoutStatsWidgetState extends State<WorkoutStatsWidget> {
  @override
  void initState() {
    super.initState();
    final stats = context.read<StatsProvider>();
    // Carichi “one-shot” (la UI reagisce con watch() + notifyListeners)
    stats.loadTodayStats();
    if (!stats.hasComputedSeries) stats.computePerformanceSeries();
    stats.loadLast10DaysDistances(days: 10);
    stats.loadLast10DaysDurations(days: 10);
    stats.loadLast10DaysCalories(days: 10);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.bodyMedium;
    final accentColor = Theme.of(context).primaryColor;

    final stats = context.watch<StatsProvider>();
    final today = stats.todayStats; // getter cache del giorno

    final calories = today?.caloriesKcal ?? 0;
    final distanceKm = today?.distanceKm ?? 0.0;
    final durationMin = today?.duration ?? Duration.zero;
    final duration = formatHhMm(durationMin);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Performance e Allenamento', style: theme.textTheme.titleMedium?.copyWith(fontSize: 20)),
        const SizedBox(height: 8),

        // Riga: 1-RM (carousel) + Calorie
        Row(
          children: [
            Expanded(child: _maxesCarouselCard(context, textStyle)),
            Expanded(
              child: _infoCard(
                context: context,
                title: 'Calorie bruciate',
                value: '$calories Kcal',
                color: accentColor,
                textStyle: textStyle,
                onInfoTap: () => _openCaloriesSheet(context),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        // Riga: Distanza + Durata
        Row(
          children: [
            Expanded(
              child: _infoCard(
                context: context,
                title: 'Distanza percorsa',
                value: '${distanceKm.toStringAsFixed(1)} km',
                color: accentColor,
                textStyle: textStyle,
                onInfoTap: () => _openDistanceSheet(context),
              ),
            ),
            Expanded(
              child: _infoCard(
                context: context,
                title: 'Durata attività',
                value: duration,
                color: accentColor,
                textStyle: textStyle,
                onInfoTap: () => _openDurationSheet(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ------------------------------
  // Card 1-RM (carousel) + sheet massimali
  // ------------------------------
  Widget _maxesCarouselCard(BuildContext context, TextStyle? textStyle) {
    final stats = context.watch<StatsProvider>();
    final accentColor = Theme.of(context).primaryColor;

    // Valore “corrente” per ciascun esercizio (ultimo punto della serie)
    const exercises = ['Squat', 'Distensioni su panca', 'Stacco da terra'];
    final lastValues = exercises.map((k) {
      final series = stats.performanceSeries[k] ?? const [];
      if (series.isEmpty) return 0.0;
      final last = series.last['weight'] as double? ?? 0.0;
      return last;
    }).toList();

    final pageCtrl = PageController();

    return Card(
      margin: const EdgeInsets.all(8.0),
      color: Colors.grey.shade900,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 100,
          child: PageView.builder(
            controller: pageCtrl,
            itemCount: exercises.length,
            itemBuilder: (context, index) {
              final exerciseNameShort = exercises[index].split(' ').first;
              final display = lastValues[index].toStringAsFixed(1);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '1-RM: $exerciseNameShort',
                          style: textStyle?.copyWith(fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.info_outline, size: 20),
                        onPressed: () => _openMaxesSheet(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$display Kg',
                    style: textStyle?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openMaxesSheet(BuildContext context) {
    final theme = Theme.of(context);
    final stats = context.read<StatsProvider>();
    final accentColor = Theme.of(context).primaryColor;

    // Converte performanceSeries -> Map<String, List<TimePoint>>
    final Map<String, List<TimePoint>> series = {
      for (final entry in stats.performanceSeries.entries)
        entry.key: entry.value
            .map((p) => TimePoint(p['date'] as DateTime, (p['weight'] as num).toDouble()))
            .toList(),
    };

    showStatsBottomSheet(
      context: context,
      title: 'Andamento Massimali',
      child: PerformanceTabView(
        series: series,
        colors: const {
          'Squat': Colors.redAccent,
          'Distensioni su panca': Colors.blueAccent,
          'Stacco da terra': Colors.greenAccent,
        },
        yFormatter: (v) => v.toStringAsFixed(0), // kg
      ),
      legend: [
        Text(
          '• L’asse X rappresenta le date (GG/MM).\n' '• L’asse Y rappresenta il massimale (1-RM) in chilogrammi.\n'
              '• Ogni punto indica il valore del massimale registrato in quel giorno.\n'
              '• Ogni tab incorpora il grafico per ogni esercizio.\n'
              '• I valori sono arrotondati ai kg interi per una lettura più pulita.',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
        ),
      ],
    );
  }

  // ------------------------------
  // Sheet Distanza (ultimi 10 giorni)
  // ------------------------------
  void _openDistanceSheet(BuildContext context) {
    final theme = Theme.of(context);
    final stats = context.read<StatsProvider>();
    final data = stats.recentDistances; // [{date: DateTime, km: double}]

    final Map<String, List<TimePoint>> series = {
      'km percorsi/giorno': data
          .map((e) => TimePoint(e['date'] as DateTime, (e['km'] as num).toDouble()))
          .toList(),
    };

    showStatsBottomSheet(
      context: context,
      title: 'Distanze percorse\n(Ultimi 10 Giorni)',
      child: PerformanceTabView(
        series: series,
        colors: const {'km percorsi/giorno': Colors.lightBlueAccent},
        yFormatter: (v) => '${v.toStringAsFixed(1)} km',
      ),
      legend: [
        Text(
              '• L’asse X rappresenta i giorni (GG/MM).\n'
              '• L’asse Y rappresenta la distanza totale percorsa in chilometri.\n'
              '• Ogni punto indica i km percorsi in quel giorno (camminata, corsa, ecc.).\n'
              '• I valori sono arrotondati alla prima cifra decimale per una migliore leggibilità.',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
        ),
      ],
    );
  }

  // ------------------------------
  // Sheet Durata (ultimi 10 giorni) – minuti
  // ------------------------------
  void _openDurationSheet(BuildContext context) {
    final theme = Theme.of(context);
    final stats = context.read<StatsProvider>();
    final data = stats.recentDurations; // [{date: DateTime, seconds: int}]

    final Map<String, List<TimePoint>> series = {
      'min attività/giorno': data.map((e) {
        final mins = (e['seconds'] as int) / 60.0;
        return TimePoint(e['date'] as DateTime, mins);
      }).toList(),
    };

    showStatsBottomSheet(
      context: context,
      title: 'Durata Attività\n(Ultimi 10 Giorni)',
      child: PerformanceTabView(
        series: series,
        colors: const {'min attività/giorno': Colors.greenAccent},
        yFormatter: (v) => '${v.toStringAsFixed(0)} min',
      ),
      legend: [
        Text(
              '• L’asse X rappresenta i giorni (GG/MM).\n'
              '• L’asse Y rappresenta la durata totale dell’attività fisica in minuti.\n'
              '• Ogni punto indica i minuti di attività svolti in quel giorno.\n'
              '• I valori sono arrotondati per una migliore leggibilità.',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
        ),
      ],
    );
  }

  // ------------------------------
  // Sheet Calorie (ultimi 10 giorni)
  // ------------------------------
  void _openCaloriesSheet(BuildContext context) {
    final theme = Theme.of(context);
    final stats = context.read<StatsProvider>();
    final data = stats.recentCalories; // [{date: DateTime, kcal: int}]

    final Map<String, List<TimePoint>> series = {
      'kcal bruciate/giorno': data
          .map((e) => TimePoint(e['date'] as DateTime, (e['kcal'] as int).toDouble()))
          .toList(),
    };

    showStatsBottomSheet(
      context: context,
      title: 'Calorie Bruciate\n(Ultimi 10 Giorni)',
      child: PerformanceTabView(
        series: series,
        colors: const {'kcal bruciate/giorno': Colors.orange},
        yFormatter: (v) => '${v.toStringAsFixed(0)} kcal',
      ),
      legend: [
        Text(
          'Stima giornaliera = peso × MET pesato × ore totali di attività.\n'
              '• L’asse X rappresenta i giorni (GG/MM).\n'
              '• L’asse Y rappresenta le calorie totali bruciate in quel giorno (kcal).\n'
              '• Ogni punto indica la stima delle kcal consumate tramite le attività registrate.\n'
              '• I valori sono arrotondati alle kcal intere per una migliore leggibilità.',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
        ),
      ],
    );
  }

  // ------------------------------
  // Card generica
  // ------------------------------
  Widget _infoCard({
    required BuildContext context,
    required String title,
    required String value,
    required Color color,
    required TextStyle? textStyle,
    VoidCallback? onInfoTap,
  }) {
    return Card(
      margin: const EdgeInsets.all(8.0),
      color: Colors.grey.shade900,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: textStyle?.copyWith(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.info_outline, size: 20),
                  onPressed: onInfoTap,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: textStyle?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// =====================================================
/// PerformanceTabView RIUTILIZZABILE (multi-serie o mono-serie)
/// =====================================================
class PerformanceTabView extends StatefulWidget {
  final Map<String, List<TimePoint>> series;
  final Map<String, Color>? colors;
  final String Function(DateTime)? xFormatter; // default: dd/MM
  final String Function(double)? yFormatter;   // default: 0 decimali
  final double Function(double min, double max)? yMaxPad; // default: *1.1
  final double Function(double min, double max)? yMinPad; // default: *0.9

  const PerformanceTabView({
    super.key,
    required this.series,
    this.colors,
    this.xFormatter,
    this.yFormatter,
    this.yMaxPad,
    this.yMinPad,
  });

  @override
  State<PerformanceTabView> createState() => _PerformanceTabViewState();
}

class _PerformanceTabViewState extends State<PerformanceTabView>
    with SingleTickerProviderStateMixin {
  TabController? _tab;

  int get _len => widget.series.keys.length;

  @override
  void initState() {
    super.initState();
    if (_len > 0) {
      _tab = TabController(length: _len, vsync: this);
    }
  }

  @override
  void didUpdateWidget(covariant PerformanceTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Se cambia il numero di serie, ricrea il controller
    if (oldWidget.series.keys.length != _len) {
      _tab?.dispose();
      _tab = _len > 0 ? TabController(length: _len, vsync: this) : null;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tab?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Se non ci sono serie o tutte vuote, mostra placeholder pulito
    final allEmpty = widget.series.isEmpty ||
        widget.series.values.every((pts) => pts.isEmpty);

    if (allEmpty) {
      return const SizedBox(
        height: 220,
        child: Center(
          child: Text(
              'Nessun dato disponibile', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    final tabs = widget.series.keys.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabBar(
          controller: _tab!,
          indicatorColor: Theme
              .of(context)
              .colorScheme
              .primary,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey,
          tabs: tabs.map((e) => Tab(text: e)).toList(),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 300,
          child: TabBarView(
            controller: _tab!,
            children: tabs.map((name) {
              final pts = widget.series[name] ?? const <TimePoint>[];
              final color = widget.colors?[name] ?? Theme
                  .of(context)
                  .colorScheme
                  .primary;
              return _lineChart(context, pts, color);
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _lineChart(BuildContext context, List<TimePoint> points, Color color) {
    if (points.isEmpty) {
      return const Center(
        child: Text(
            'Nessun dato disponibile', style: TextStyle(color: Colors.grey)),
      );
    }

    // 1) Ordina e clampa i dati (niente negativi)
    final sorted = [...points]..sort((a, b) => a.x.compareTo(b.x));
    final safePts = sorted.map((p) =>
        TimePoint(p.x, p.y.isFinite ? (p.y < 0 ? 0 : p.y) : 0)).toList();

    final spots = safePts
        .map((p) => FlSpot(p.x.millisecondsSinceEpoch.toDouble(), p.y))
        .toList();

    double minX = spots.first.x;
    double maxX = spots.last.x;

    final ys = safePts.map((e) => e.y).toList();
    double minY = 0; // 2) sempre ≥ 0 per grafici di questo tipo
    double maxY = ys.reduce((a, b) => a > b ? a : b);
    if (maxY == 0) maxY = 1; // evita asse piatto quando tutti zero
    maxY *= 1.15; // padding comodo in alto

    // X-range “respirato”
    if (minX == maxX) {
      const dayMs = 86400000;
      minX -= dayMs;
      maxX += dayMs;
    }
    final double xRange = (maxX - minX).abs();
    final double safeXInterval = xRange > 0 ? xRange / 3 : 1;

    // 3) intervallo Y “nice” (1, 2, 5, 10, …)
    double _niceInterval(double range) {
      // evitiamo NaN/negativi/zero
      if (!range.isFinite || range <= 0) return 1.0;

      // target ≈ 5 tacche
      final raw = range / 5.0;

      // 10^floor(log10(raw))
      final exp = (math.log(raw) / math.ln10).floor();
      final pow10 = math.pow(10, exp).toDouble();

      final digit = raw / pow10;
      double step;
      if (digit < 1.5) {
        step = 1;
      } else if (digit < 3.5) {
        step = 2;
      } else if (digit < 7.5) {
        step = 5;
      } else {
        step = 10;
      }
      return step * pow10;
    }
    final yRange = (maxY - minY).abs();
    final yInterval = _niceInterval(yRange);

    final xf = widget.xFormatter ??
            (d) => '${d.day.toString().padLeft(2, '0')}/${d.month
            .toString()
            .padLeft(2, '0')}';
    final yf = widget.yFormatter ?? (v) => v.toStringAsFixed(0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      child: LineChart(
        LineChartData(
          minX: minX,
          maxX: maxX,
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(show: true),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
              enabled: true,
              touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (touchedSpots) {
                  return touchedSpots.map((ts) {
                    final d = DateTime.fromMillisecondsSinceEpoch(ts.x.toInt());
                    final labelX = xf(d);
                    final labelY = yf(ts.y);
                    return LineTooltipItem(
                      '$labelX: $labelY',
                      const TextStyle(color: Colors.white, fontSize: 12),
                    );
                  }).toList();
                },
              )
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: yInterval, // <- intervallo stabile
                getTitlesWidget: (v, _) =>
                    Text(yf(v),
                        style: const TextStyle(
                            fontSize: 10, color: Colors.grey)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: safeXInterval,
                getTitlesWidget: (v, _) {
                  final d = DateTime.fromMillisecondsSinceEpoch(v.toInt());
                  return Text(xf(d),
                      style: const TextStyle(fontSize: 10, color: Colors.grey));
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              // Se la tua fl_chart lo supporta:
              isCurved: true,
              preventCurveOverShooting: true,
              // <- evita overshoot sotto zero
              // Se NON compila, sostituisci le due righe sopra con:
              // isCurved: false,
              color: color,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(show: false),
            ),
          ],
        ),
      ),
    );
  }
}