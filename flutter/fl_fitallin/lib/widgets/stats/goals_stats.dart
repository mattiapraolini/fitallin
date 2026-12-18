import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../widgets/stats/bottom_sheet_stats.dart';
import '../../widgets/nutrition/widget_grafico_acqua.dart';

class WeightRecord {
  final DateTime date;
  final double weight;

  WeightRecord({required this.date, required this.weight});
}

class GoalsStatsWidget extends StatefulWidget {
  final List<WeightRecord> allRecords;
  final double? targetWeight; // <-- ora nullable
  final DateTime? goalStartDate;
  final DateTime? goalTargetDate;
  final double? startWeight;

  const GoalsStatsWidget({
    super.key,
    required this.allRecords,
    required this.targetWeight,
    this.goalStartDate,
    this.goalTargetDate,
    this.startWeight,
  });

  @override
  State<GoalsStatsWidget> createState() => _GoalsStatsWidgetState();
}

class _GoalsStatsWidgetState extends State<GoalsStatsWidget> {
  List<WeightRecord> get goalRecords {
    if (widget.allRecords.isEmpty) return [];
    final sorted = [...widget.allRecords]..sort((a, b) => a.date.compareTo(b.date));
    if (widget.goalStartDate != null) {
      final goalStart = widget.goalStartDate!;
      return sorted.where((r) {
        return r.date.isAtSameMomentAs(goalStart) || r.date.isAfter(goalStart);
      }).toList();
    }
    return sorted;
  }

  void _openInfoBottomSheet() {
    final theme = Theme.of(context);
    final records = goalRecords;

    final startWeight =
        widget.startWeight ?? (records.isNotEmpty ? records.first.weight : 70.0);
    final currentWeight = records.isNotEmpty ? records.last.weight : startWeight;
    final targetWeight = widget.targetWeight;

    // Se non esiste un targetWeight, mostra un bottom sheet informativo semplice
    if (targetWeight == null) {
      showStatsBottomSheet(
        context: context,
        title: 'Dettagli progresso',
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            'Nessun obiettivo di peso impostato. Imposta un obiettivo nelle impostazioni degli obiettivi per visualizzare analisi dettagliate.',
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
      return;
    }

    // Calcolo giorni rimanenti e kg da perdere/guadagnare
    String daysToTargetText = 'Nessuna data obiettivo impostata.';
    String weeklyChangeText = 'Nessuna data obiettivo impostata.';
    if (widget.goalTargetDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final goalDate = DateTime(widget.goalTargetDate!.year, widget.goalTargetDate!.month, widget.goalTargetDate!.day);
      final daysDiff = goalDate.difference(today).inDays;
      final totalChange = targetWeight - currentWeight;

      if (daysDiff > 0) {
        daysToTargetText = '$daysDiff giorni';
        if (daysDiff >= 7) {
          final weeklyChange = totalChange / (daysDiff / 7);
          weeklyChangeText = '${weeklyChange.toStringAsFixed(2)} kg/settimana';
        } else {
          final dailyChange = totalChange / daysDiff;
          weeklyChangeText =
          '${(dailyChange * daysDiff).toStringAsFixed(2)} kg rimasti (${dailyChange.toStringAsFixed(2)} kg/giorno)';
        }
      } else if (daysDiff == 0) {
        daysToTargetText = 'Oggi';
        weeklyChangeText = '${totalChange.toStringAsFixed(2)} kg oggi';
      } else {
        daysToTargetText = 'Data passata';
        weeklyChangeText = 'N/A';
      }
    }

    // Creazione punti del grafico per i record
    final List<FlSpot> recordSpots = [];
    recordSpots.add(FlSpot(0, startWeight));
    for (var i = 0; i < records.length; i++) {
      if (records[i].weight != startWeight || i != 0) {
        recordSpots.add(FlSpot((recordSpots.length).toDouble(), records[i].weight));
      }
    }

    // Pallino rosso separato per goalTargetDate
    FlSpot? targetDateSpot;
    if (widget.goalTargetDate != null) {
      targetDateSpot = FlSpot(recordSpots.length.toDouble(), targetWeight);
    }

    final allWeights = [startWeight, targetWeight, ...records.map((r) => r.weight)];
    final minWeight = allWeights.reduce((a, b) => a < b ? a : b);
    final maxWeight = allWeights.reduce((a, b) => a > b ? a : b);
    final margin = (maxWeight - minWeight) * 0.1;
    final minY = minWeight - margin;
    final maxY = maxWeight + margin;
    final yInterval = ((maxY - minY) / 5).ceilToDouble();
    final minX = 0.0;
    final maxX = targetDateSpot != null ? targetDateSpot.x + 0.5 : (recordSpots.length - 1).toDouble() + 0.5;

    final chartWidget = LineChart(
      LineChartData(
        minX: minX,
        maxX: maxX,
        minY: minY,
        maxY: maxY,
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: yInterval,
              getTitlesWidget: (value, meta) => Text(
                value.toStringAsFixed(1),
                style: const TextStyle(fontSize: 10, color: Colors.white70),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (value, meta) {
                if (value < 0) return const SizedBox.shrink();
                final index = value.round();
                final isTarget = targetDateSpot != null && index == targetDateSpot.x.round();
                final date = isTarget
                    ? widget.goalTargetDate
                    : (index - 1 >= 0 && index - 1 < records.length
                    ? records[index - 1].date
                    : (records.isNotEmpty ? records.last.date : DateTime.now()));
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${date?.day}/${date?.month}',
                    style: TextStyle(
                      fontSize: 10,
                      color: isTarget ? Colors.redAccent : Colors.white70,
                      fontWeight: isTarget ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                );
              },
            ),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: true),
        lineBarsData: [
          LineChartBarData(
            spots: recordSpots,
            isCurved: true,
            color: theme.primaryColor,
            barWidth: 3,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) =>
                  FlDotCirclePainter(radius: 4, color: theme.primaryColor),
            ),
          ),
          if (targetDateSpot != null)
            LineChartBarData(
              spots: [targetDateSpot],
              isCurved: false,
              color: Colors.red,
              barWidth: 0,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) =>
                    FlDotCirclePainter(radius: 6, color: Colors.red, strokeWidth: 0),
              ),
            ),
        ],
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: targetWeight,
              color: Colors.redAccent,
              strokeWidth: 2,
              dashArray: [5, 5],
              label: HorizontalLineLabel(
                show: true,
                alignment: Alignment.topRight,
                labelResolver: (line) => 'Obiettivo ${targetWeight.toStringAsFixed(1)} kg',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    // Info principali da mostrare in alto nel bottom sheet
    final infoLines = <Widget>[
      Text('• Giorni fino alla data obiettivo: $daysToTargetText',
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70)),
      const SizedBox(height: 4),
      Text('• Peso da perdere/guadagnare: $weeklyChangeText',
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70)),
    ];

    final legend = 'Legenda:\n• La barra di progresso esterna indica il progresso percentuale.\n'
        '• La freccia indica se puntando ad aumentare o perdere peso.\n'
        '• La linea rossa mostra è di riferimento verso il tuo obiettivo.\n'
        '• I vari pallini gialli mostrano lo sviluppo del tuo percorso basandosi sulle registrazioni biometriche inserite.';

    // Mostra il bottom sheet
    showStatsBottomSheet(
      context: context,
      title: 'Dettagli progresso',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...infoLines,
          const SizedBox(height: 16),
          // grafico in fondo, sopra la legenda
          SizedBox(
            height: 250,
            child: chartWidget,
          ),
          const SizedBox(height: 16),
          Text(legend,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final records = goalRecords;
    final startWeight =
        widget.startWeight ?? (records.isNotEmpty ? records.first.weight : 70.0);
    final currentWeight =
    records.isNotEmpty ? records.last.weight : startWeight;
    final targetWeight = widget.targetWeight;

    final hasWeightGoal = targetWeight != null;

    // calcoli solo se esiste un obiettivo
    final isWeightLoss =
    hasWeightGoal ? targetWeight! < startWeight : false;

    final progress = hasWeightGoal
        ? (targetWeight != startWeight
        ? (isWeightLoss
        ? ((startWeight - currentWeight) /
        (startWeight - targetWeight!))
        .clamp(0.0, 1.0)
        : ((currentWeight - startWeight) /
        (targetWeight! - startWeight))
        .clamp(0.0, 1.0))
        : 0.0)
        : 0.0;

    final goalReached = hasWeightGoal
        ? (isWeightLoss
        ? currentWeight <= targetWeight!
        : currentWeight >= targetWeight!)
        : false;

    final progressColor = goalReached ? Colors.green : Colors.yellow;

    final percentageText = hasWeightGoal
        ? '${isWeightLoss ? '↓' : '↑'} ${(progress * 100).toStringAsFixed(1)}%'
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Obiettivi corporei',
          style: theme.textTheme.titleMedium?.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 8),

        // --------------------------------------------------------
        // PRIMA: Sezione ACQUA
        // --------------------------------------------------------
        Card(
          margin: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                            'Progresso obiettivo idrico (ultimi 7gg)', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    // Pulsante info
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: IconButton(
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          Icons.info_outline,
                          color: theme.primaryColor,
                          size: 18,
                        ),
                        onPressed: () {
                          showStatsBottomSheet(
                            context: context,
                            title: 'Consumo di acqua',
                            info: [
                              Text(
                                'Il grafico mostra il consumo di acqua registrato negli ultimi 7 giorni.\n '
                                    'Ogni barra rappresenta la quantità totale di acqua bevuta in quel giorno '
                                    'rispetto all’obiettivo giornaliero impostato.\n\n'
                                    'Mantenere una buona idratazione aiuta la termoregolazione, le prestazioni '
                                    'fisiche e la concentrazione durante la giornata.',
                                style: Theme.of(context).textTheme.bodyMedium,
                                textAlign: TextAlign.justify,
                              ),
                            ],
                            child: Icon(
                              Icons.local_drink,
                              color: Theme.of(context).primaryColor,
                              size: 80,
                            ),
                            legend: [
                              Text(
                                  'Cerca di distribuire l’assunzione di acqua durante tutta la giornata, '
                                      'non solo ai pasti o durante l’allenamento.',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                                  textAlign: TextAlign.center
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 100, width: double.infinity, child: WidgetGraficoAcqua()),
              ],
            ),
          ),
        ),

        // --------------------------------------------------------
        // SECONDA: Sezione PESO (banner o card)
        // --------------------------------------------------------
        if (!hasWeightGoal)
          Card(
            color: Colors.red.shade100,
            margin: const EdgeInsets.symmetric(vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.flag_outlined, color: Colors.red.shade900),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Nessun obiettivo di peso impostato.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.red.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            color: theme.cardTheme.color,
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Progresso obiettivo di peso',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: Icon(Icons.info_outline,
                            color: theme.primaryColor, size: 20),
                        onPressed: _openInfoBottomSheet,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 20,
                        backgroundColor: Colors.black,
                        color: progressColor,
                      ),
                      Text(
                        percentageText,
                        style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Iniziale: ${startWeight.toStringAsFixed(1)} kg',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: Colors.white70),
                      ),
                      Text(
                        'Attuale: ${currentWeight.toStringAsFixed(1)} kg',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: Colors.white70),
                      ),
                      Text(
                        'Obiettivo: ${targetWeight!.toStringAsFixed(1)} kg',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
