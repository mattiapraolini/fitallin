import 'package:provider/provider.dart';

import '../../providers/goals_provider.dart';
import '../../services/repository/acqua_repository.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class WidgetGraficoAcqua extends StatefulWidget{
  const WidgetGraficoAcqua({super.key});

  @override
  State<WidgetGraficoAcqua> createState() => _WidgetGraficoAcquaState();

}

class _WidgetGraficoAcquaState extends State<WidgetGraficoAcqua> {
  final AcquaRepository _repo = AcquaRepository();
  List<double>_dati = [];
  bool _loading = true;
  double? _obiettivoAcqua;

  @override
  void initState(){
    super.initState();
    _caricaUltimiDati();

  }

  Future<void> _caricaUltimiDati() async {
    final oggi = DateTime.now();
    final ultimiSetteGiorni = oggi.subtract(const Duration(days: 6));

    List<double> dati = [];

    for (int i = 0; i < 7; i++) {
      final giorno = ultimiSetteGiorni.add(Duration(days: i));
      final data = "${giorno.year}-${giorno.month}-${giorno.day}";

      double quantita = await _repo.getAcquaByData(data);
      dati.add(quantita);
    }

    final goals = Provider.of<GoalsProvider>(context, listen: false);

    setState(() {
      _dati = dati;
      _obiettivoAcqua = goals.selectedGoal;
      _loading = false;
    });
  }



  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Calcola il valore massimo reale tra tutte le barre
    final maxVal = _dati.reduce((a, b) => a > b ? a : b);
    final obiettivo = _obiettivoAcqua ?? 2000;

    // Se nessuna barra supera l’obiettivo → background = obiettivo
    // Se almeno una la supera → background = barra più alta
    final backgroundHeight = (maxVal >= obiettivo) ? maxVal : obiettivo;

    // maxY per il grafico
    final maxY = backgroundHeight;

    return AspectRatio(
      aspectRatio: 1.8,
      child: BarChart(
          BarChartData(
            barGroups: List.generate(_dati.length, (i) {
              final valoreBarra = _dati[i];

              return BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: valoreBarra,
                    width: 20,
                    borderRadius: BorderRadius.circular(6),
                    gradient: (valoreBarra >= (_obiettivoAcqua ?? 2000))
                        ? LinearGradient(
                      colors: [Colors.green[300]!, Colors.green[600]!], // verde -> verde chiaro
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    )
                        : LinearGradient(
                      colors: [Colors.blue[300]!, Colors.blue[600]!], // blu -> blu chiaro
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: backgroundHeight, // dinamico
                      color: Colors.white12,
                    ),
                  ),
                ],
              );
            }),

            // ---------------------
            // LINEA OBIETTIVO
            // ---------------------
            extraLinesData: ExtraLinesData(
              horizontalLines: [
                HorizontalLine(
                  y: _obiettivoAcqua ?? 2000, // fallback a 2.0 se null
                  color: Colors.redAccent,
                  strokeWidth: 2,
                  dashArray: [6, 4],
                  label: HorizontalLineLabel(
                    show: true,
                    alignment: Alignment.topRight,
                    labelResolver: (line) =>
                    'Obiettivo ${(_obiettivoAcqua ?? 2000).toStringAsFixed(0)} ml',
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final oggi = DateTime.now();
                    final setteGiorniFa = oggi.subtract(const Duration(days: 6));
                    final giorno = setteGiorniFa.add(Duration(days: value.toInt()));
                    final label = DateFormat('dd/MM').format(giorno);
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        label,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    );
                  },
                ),
              ),
            ),

            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            minY: 0,
            maxY: maxY * 1.1, // piccolo margine sopra la barra più alta
          ),
      ),
    );
  }
}