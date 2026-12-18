import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:percent_indicator/percent_indicator.dart';

import '../../models/workout_day_stats.dart';
import '../../providers/stats_provider.dart';
import '../../util/nutrition_progress_color.dart';
import '../../widgets/stats/bottom_sheet_stats.dart';

class NutritionStatsWidget extends StatelessWidget {
  const NutritionStatsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.bodyMedium;
    final stats = context.watch<StatsProvider>();

    final burnedCalories = stats.todayStats?.caloriesKcal ?? 0;

    final gender = stats.gender.toLowerCase();
    final bmr = stats.bmr;
    final tdee = stats.todayTdee;

    return FutureBuilder<WorkoutDayStats>(
      future: stats.loadTodayStats(), // carica sia bruciate che ingerite
      builder: (context, snap) {
        final kcalIngeriteOggi = stats.todayReachedCalories;

        final formulaBmr = (gender == 'maschio' || gender == 'male')
            ? '*Uomini:* 10 × peso(kg) + 6.25 × altezza(cm) − 5 × età + 5'
            : '*Donne:* 10 × peso(kg) + 6.25 × altezza(cm) − 5 × età − 161';

        final formulaTdee = (burnedCalories != null && burnedCalories > 0)
            ? '''**TDEE = BMR + kcal bruciate oggi**
 (avendo calorie bruciate durante la giornata)'''
            : '''**TDEE = BMR × fattore di attività**
 (non avendo calorie bruciate registrate oggi)''';

        final cardsData = [
          _buildCircleCardData(
            title: 'BMR',
            value: '${bmr.toStringAsFixed(0)} kcal',
            //colorazione in modalità "semplice"
            percent: (bmr > 0 ? (kcalIngeriteOggi / bmr).clamp(0.0, 1.0) : 0.0),
            color: getNutritionProgressColor(
              type: NutritionProgressType.bmr,
              kcalTotali: kcalIngeriteOggi,
              bmr: bmr.toInt(),
              tdee: tdee.toInt(),
            ),
            infoTitle: 'Metabolismo Basale',
            infoText:
            '''Il BMR rappresenta l'energia consumata dal corpo a riposo.

*Formula Mifflin–St Jeor:*
$formulaBmr
              
Legenda colorazione progresso BMR:
In base alle calorie totali assunte oggi, il progresso calorico viene rappresentato
con una sequenza di colori che indica la tua situazione energetica:
 • Rosso:
 kcal<BMR → il corpo non riceve abbastanza energia nemmeno per le funzioni vitali a riposo;
 • Verde:
 kcal>=BMR: l’apporto energetico copre almeno le necessità basali;
              
È la base per stimare il tuo fabbisogno calorico giornaliero (TDEE).''',
          ),
          _buildCircleCardData(
            title: 'TDEE',
            value: '${tdee.toStringAsFixed(0)} kcal',
            percent: (tdee > 0 ? (kcalIngeriteOggi / tdee).clamp(0.0, 1.0) : 0.0),
            //colorazione modalità a più colori
            color: getNutritionProgressColor(
              type: NutritionProgressType.tdee,
              kcalTotali: kcalIngeriteOggi,
              bmr: bmr.toInt(),
              tdee: tdee.toInt(),
            ),
            infoTitle: 'Fabbisogno Calorico Totale (giornaliero)',
            infoText: '''Il TDEE (Total Daily Energy Expenditure) rappresenta il dispendio energetico totale giornaliero.
              
Formula utilizzata:
$formulaTdee
               
Fattori tipici:
 • Sedentario ×1.2  
 • Leggermente attivo ×1.375  
 • Moderatamente attivo ×1.55  
 • Molto attivo ×1.725  
 • Estremamente attivo ×1.9
              
Legenda colorazione progresso TDEE:
In base alle calorie totali assunte oggi, il progresso calorico viene rappresentato
 con una sequenza di colori che indica la tua situazione energetica:
1)Rosso
 • Calorie inferiori al BMR → apporto insufficiente per le funzioni vitali;
2)Arancione
 • Calorie comprese tra BMR e (TDEE − 500kcal) → deficit calorico marcato;
3)Giallo
 • Calorie tra (TDEE − 500 kcal) e TDEE → deficit lieve o mantenimento sostenibile;
4)Verde
 • Calorie tra TDEE e TDEE+10% → range ottimale per mantenimento o aumento massa controllato;
5)Giallo
 • Calorie tra TDEE+10% e TDEE+20% → surplus moderato;
6)Rosso(scuro)
 • Oppure superiori a TDEE+20% → surplus calorico eccessivo;'''
          ),
        ];


        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Metabolismo e Nutrizione',
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 8),
            Row(
              children: cardsData
                  .map((d) => Expanded(
                child: _buildCircleCard(
                  context: context,
                  title: d.title,
                  value: d.value,
                  percent: d.percent,
                  color: d.color,
                  textStyle: textStyle,
                  infoTitle: d.infoTitle,
                  infoText: d.infoText,
                ),
              ))
                  .toList(),
            ),
          ],
        );
      },
    );
  }

  _CardData _buildCircleCardData({
    required String title,
    required String value,
    required double percent,
    required Color color,
    required String infoTitle,
    required String infoText,
  }) =>
      _CardData(
        title: title,
        value: value,
        percent: percent,
        color: color,
        infoTitle: infoTitle,
        infoText: infoText,
      );

  Widget _buildCircleCard({
    required BuildContext context,
    required String title,
    required String value,
    required double percent,
    required Color color,
    required TextStyle? textStyle,
    required String infoTitle,
    required String infoText,
  }) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.all(8.0),
      color: Colors.grey.shade900,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(title,
                      style: textStyle?.copyWith(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.info_outline, size: 20),
                  onPressed: () => showStatsBottomSheet(
                    context: context,
                    title: infoTitle,
                    child: Text(infoText, style: theme.textTheme.bodyMedium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            CircularPercentIndicator(
              radius: 60,
              lineWidth: 10,
              percent: percent,
              center: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: textStyle)),
              progressColor: color,
              backgroundColor: Colors.black,
            ),
          ],
        ),
      ),
    );
  }
}

class _CardData {
  final String title;
  final String value;
  final double percent;
  final Color color;
  final String infoTitle;
  final String infoText;
  _CardData({
    required this.title,
    required this.value,
    required this.percent,
    required this.color,
    required this.infoTitle,
    required this.infoText,
  });
}
