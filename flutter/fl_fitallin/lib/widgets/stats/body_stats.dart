import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../providers/profile_provider.dart';
import '../../providers/records_provider.dart';
import '../../providers/stats_provider.dart';
import '../../widgets/stats/bottom_sheet_stats.dart';
import '../../models/record_data.dart';

// ------------------ FUNZIONE BOTTOM SHEET BMI ------------------
void showBMIBottomSheet({
  required BuildContext context,
  required List<RecordData> allRecords,
  required String gender,
}) {
  final records = allRecords
      .where((r) => (r.userWeight ?? 0) > 0 && (r.userHeight ?? 0) > 0)
      .toList();

  final descriptionBmi = (gender) {
    switch (gender) {
      case 'Maschio':
        return "Gli uomini tendono ad avere più massa muscolare: un BMI alto potrebbe non indicare un eccesso di grasso.";
      case 'Femmina':
        return "Le donne tendono ad avere più massa grassa: a parità di BMI potrebbero avere un rischio maggiore.";
      default:
        return "Il BMI è un indicatore generale e va interpretato insieme ad altri parametri di salute.";
    }
  }(gender);

  final bmiRanges = [
    {'label': 'Sottopeso', 'min': 0.0, 'max': 18.5, 'color': Colors.blue},
    {'label': 'Normale', 'min': 18.5, 'max': 24.9, 'color': Colors.green},
    {'label': 'Sovrappeso', 'min': 25, 'max': 29.9, 'color': Colors.yellow[700]!},
    {'label': 'Obeso', 'min': 30, 'max': 34.9, 'color': Colors.orange},
    {'label': 'Estremamente Obeso', 'min': 35, 'max': 40, 'color': Colors.red},
  ];

  showStatsBottomSheet(
    context: context,
    title: 'Indice di Massa Corporea (BMI)',
    info: [
      Text(
        descriptionBmi,
        style: Theme.of(context).textTheme.bodyMedium,
        textAlign: TextAlign.justify,
      ),
    ],
    child: Builder(builder: (context) {
      final bmiData = records.take(10).toList().reversed.map((record) {
        final dateStr =
            "${record.date.day.toString().padLeft(2, '0')}/${record.date.month.toString().padLeft(2, '0')}";
        final bmi = ((record.userWeight ?? 0) as num).toDouble() /
            pow(((record.userHeight ?? 1) as num).toDouble() / 100, 2);
        return {'date': dateStr, 'bmi': bmi};
      }).toList();

      if (bmiData.isEmpty) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 32),
          alignment: Alignment.center,
          child: Text(
            'Nessun dato disponibile',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        );
      }

      const double chartHeight = 200;
      const double dotRadius = 6;
      final double minBmi = 10.0;
      final double maxBmi = 40.0;

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: chartHeight,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double width = constraints.maxWidth;
                final double spacing = width / bmiData.length.toDouble();

                return Stack(
                  children: [
                    // Fasce BMI come sfondo
                    for (var range in bmiRanges)
                      Positioned(
                        top: chartHeight *
                            (1 - ((range['max'] as num).toDouble() - minBmi) / (maxBmi - minBmi)),
                        height: chartHeight *
                            (((range['max'] as num).toDouble() - (range['min'] as num).toDouble()) /
                                (maxBmi - minBmi)),
                        left: 0,
                        right: 0,
                        child: Container(
                          color: (range['color'] as Color).withOpacity(0.2),
                        ),
                      ),

                    // Linea e pallini colorati per fascia BMI
                    CustomPaint(
                      size: Size(width, chartHeight),
                      painter: _BMIChartPainter(
                        data: bmiData,
                        minBmi: minBmi,
                        maxBmi: maxBmi,
                        spacing: spacing,
                        ranges: bmiRanges,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          // Date sotto ogni pallino
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: bmiData.map((d) {
              return Expanded(
                child: Center(
                  child: Text(
                    d['date'] as String? ?? '',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          // Immagine esplicativa adattiva
          LayoutBuilder(
            builder: (context, constraints) {
              return Image.asset(
                gender == 'Maschio'
                    ? 'assets/images/stats/bmi_men_lgnd.png'
                    : 'assets/images/stats/bmi_women_lgnd.png',
                width: constraints.maxWidth,       // occuperà tutta la larghezza disponibile
                fit: BoxFit.contain,               // si adatta proporzionalmente
              );
            },
          ),
        ],
      );
    }),
  );
}

// ------------------ CustomPainter aggiornato ------------------
class _BMIChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;
  final double minBmi;
  final double maxBmi;
  final double spacing;
  final List<Map<String, dynamic>> ranges;

  _BMIChartPainter({
    required this.data,
    required this.minBmi,
    required this.maxBmi,
    required this.spacing,
    required this.ranges,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final List<Offset> points = [];

    for (int i = 0; i < data.length; i++) {
      final bmi = (data[i]['bmi'] as num).toDouble();

      // Determina il colore del pallino in base alla fascia
      Color dotColor = Colors.blue;
      for (var range in ranges) {
        if (bmi >= (range['min'] as num).toDouble() &&
            bmi < (range['max'] as num).toDouble()) {
          dotColor = range['color'] as Color;
          break;
        }
      }

      final x = i * spacing + spacing / 2;
      final y = size.height * (1 - ((bmi - minBmi) / (maxBmi - minBmi)));
      points.add(Offset(x, y));

      final Paint dotPaint = Paint()..color = dotColor;
      canvas.drawCircle(Offset(x, y), 6, dotPaint);
    }

    // Linea tra i punti
    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ------------------ CLASSE BodyStatsWidget ------------------
class BodyStatsWidget extends StatelessWidget {
  const BodyStatsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.bodyMedium;
    final accentColor = theme.primaryColor;

    final profileProvider = Provider.of<ProfileProvider>(context);
    final recordsProvider = Provider.of<RecordsProvider>(context);
    final statsProvider = Provider.of<StatsProvider>(context);

    final weight = statsProvider.latestWeight;
    final height = statsProvider.latestHeight;
    final composition = statsProvider.bodyComposition;

    final bmi = composition['bmi'] ?? 0.0;
    final leanMass = composition['leanMass'] ?? 0.0;
    final fatMass = composition['fatMass'] ?? 0.0;
    final leanPercent = composition['leanPercent'] ?? 0.0;
    final fatPercent = composition['fatPercent'] ?? 0.0;

    // Definizione fasce BMI
    final List<Map<String, dynamic>> bmiRanges = [
      {'label': 'Sottopeso', 'min': 0.0, 'max': 18.5, 'color': Colors.blue},
      {'label': 'Normale', 'min': 18.5, 'max': 24.9, 'color': Colors.green},
      {'label': 'Sovrappeso', 'min': 25.0, 'max': 29.9, 'color': Colors.yellow[700]!},
      {'label': 'Obeso', 'min': 30.0, 'max': 34.9, 'color': Colors.orange},
      {'label': 'Estremamente Obeso', 'min': 35.0, 'max': 40.0, 'color': Colors.red},
    ];


    // Range realistico per la barra (usato anche per la posizione)
    const minBmi = 10.0;
    const maxBmi = 40.0;



    final hasValidData = weight > 0 && height > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Valori corporei',
            style: theme.textTheme.titleMedium?.copyWith(fontSize: 20)),
        const SizedBox(height: 8),

        // -------------------
        // BMI Card
        // -------------------
        Card(
          color: theme.cardTheme.color,
          elevation: theme.cardTheme.elevation ?? 4,
          shape: theme.cardTheme.shape,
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
                        'Indice di Massa Corporea',
                        style:
                        textStyle?.copyWith(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.info_outline, color: accentColor, size: 20),
                      onPressed: () {
                        showBMIBottomSheet(
                          context: context,
                          allRecords: recordsProvider.records,
                          gender: profileProvider.gender,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    hasValidData ? bmi.toStringAsFixed(1) : '--',
                    style: textStyle?.copyWith(
                        fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 30,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final barWidth = constraints.maxWidth;


                      return Stack(
                        children: [
                          // Fasce colorate BMI proporzionate
                          Stack(
                            children: bmiRanges.map((range) {
                              final double start = ((range['min'] as num).toDouble() - minBmi) / (maxBmi - minBmi);
                              final double end = ((range['max'] as num).toDouble() - minBmi) / (maxBmi - minBmi);

                              return Positioned(
                                left: start * barWidth,
                                width: (end - start) * barWidth,
                                top: 0,
                                bottom: 0,
                                child: Container(
                                  color: (range['color'] as Color),
                                  margin: const EdgeInsets.symmetric(horizontal: 0.5),
                                ),
                              );
                            }).toList(),
                          ),

                          // Indicatore posizione utente proporzionato
                          if (hasValidData)
                            Positioned(
                              left: (((bmi - minBmi) / (maxBmi - minBmi)) * barWidth - 1.5)
                                  .clamp(0.0, barWidth - 3),
                              top: 0,
                              bottom: 0,
                              child: Container(
                                width: 3,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.4),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasValidData
                      ? 'Categoria di peso: ${statsProvider.bmiCategory(bmi)}'
                      : 'Dati mancanti',
                  style: textStyle?.copyWith(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        // -------------------
        // Massa Magra & Massa Grassa Card
        // -------------------
        Card(
          color: theme.cardTheme.color,
          elevation: theme.cardTheme.elevation ?? 4,
          shape: theme.cardTheme.shape,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Massa Magra
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Massa Magra',
                              style: textStyle?.copyWith(
                                  fontWeight: FontWeight.bold)),
                          IconButton(
                            icon: Icon(Icons.info_outline, color: accentColor, size: 18),
                            onPressed: () {
                              showStatsBottomSheet(
                                context: context,
                                title: 'Massa Magra',
                                info: [
                                  Text(
                                      'La massa magra rappresenta il peso complessivo di muscoli, ossa, organi e acqua corporea, '
                                      'escludendo la massa grassa. È un indicatore importante della composizione corporea e '
                                      'della salute muscolare.\n\n'
                                      '- Se sono presenti circonferenze vita, collo e fianchi, viene utilizzata la formula US Navy:\n'
                                      '  Massa grassa (%) = 495 / (1.29579 - 0.35004 * log10(vita-collo) + 0.22100 * log10(altezza)) - 450\n'
                                      '  Massa magra = peso corporeo - massa grassa\n\n'
                                      '- Altrimenti, si usa Boer:\n'
                                      '  Maschi: LBW = 0.407 * peso + 0.267 * altezza - 19.2\n'
                                      '  Femmine: LBW = 0.252 * peso + 0.473 * altezza - 48.3',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                    textAlign: TextAlign.justify,
                                  ),
                                ],
                                child: Icon(
                                  Icons.fitness_center,
                                  color: Theme.of(context).primaryColor,
                                  size: 80,
                                ),
                                legend: [
                                  Text(
                                    'Aumentare la massa magra può migliorare il metabolismo e la forza fisica.',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      CircularPercentIndicator(
                        radius: 50,
                        lineWidth: 10,
                        percent: hasValidData ? leanPercent : 0.0,
                        center: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            hasValidData
                                ? '${(leanPercent * 100).toStringAsFixed(0)}%'
                                : '--',
                            style: textStyle,
                          ),
                        ),
                        progressColor: accentColor,
                        backgroundColor: Colors.black,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hasValidData
                            ? '${leanMass.toStringAsFixed(1)} kg'
                            : '',
                        style: textStyle?.copyWith(color: Colors.grey),
                      ),
                    ],
                  ),
                ),

                Container(width: 1, height: 120, color: Colors.grey.shade700),

                // Massa Grassa
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Massa Grassa',
                              style: textStyle?.copyWith(
                                  fontWeight: FontWeight.bold)),
                          IconButton(
                            icon: Icon(Icons.info_outline, color: accentColor, size: 18),
                            onPressed: () {
                              showStatsBottomSheet(
                                context: context,
                                title: 'Massa Grassa',
                                info: [
                                  Text(
                                    'La massa grassa include tutto il tessuto adiposo del corpo. '
                                        'Una percentuale troppo alta può aumentare il rischio di problemi cardiovascolari, '
                                        'mentre una troppo bassa può compromettere funzioni ormonali e immunitarie.\n\n'
                                        'Formula utilizzata:\n'
                                        '- Massa grassa (%) = 100 - Massa magra (%)\n'
                                        '- Massa grassa (kg) = peso corporeo * (Massa grassa (%) / 100)',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                    textAlign: TextAlign.justify,
                                  ),
                                ],
                                child: Icon(
                                  Icons.monitor_weight,
                                  color: accentColor,
                                  size: 80,
                                ),
                                legend: [
                                  Text(
                                    'Valori consigliati: 10–20% per gli uomini, 18–28% per le donne (variabili con età e stile di vita).',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      CircularPercentIndicator(
                        radius: 50,
                        lineWidth: 10,
                        percent: hasValidData ? fatPercent : 0.0,
                        center: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            hasValidData
                                ? '${(fatPercent * 100).toStringAsFixed(0)}%'
                                : '--',
                            style: textStyle,
                          ),
                        ),
                        progressColor: accentColor,
                        backgroundColor: Colors.black,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hasValidData
                            ? '${fatMass.toStringAsFixed(1)} kg'
                            : '',
                        style: textStyle?.copyWith(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

