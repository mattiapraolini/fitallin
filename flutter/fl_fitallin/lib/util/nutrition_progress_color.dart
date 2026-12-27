import 'package:flutter/material.dart';

enum NutritionProgressType {
  bmr, //SOLO rosso/verde
  tdee, //logica a più colori
}

Color getNutritionProgressColor({
  required NutritionProgressType type,
  required double kcalTotali,
  required int bmr,
  required int tdee,
}) {
  if (bmr <= 0) {
    return Colors.grey; // stato neutro / dati non disponibili
  }

  //per progress bar BMR
  switch (type) {
    case NutritionProgressType.bmr:
      return _getBmrColor(
        kcalTotali:  kcalTotali,
        bmr: bmr,
      );

    //per progress bar TDEE
    case NutritionProgressType.tdee:
      return _getTdeeColor(
        kcalTotali: kcalTotali,
        bmr: bmr,
        tdee: tdee,
      );
  }
}

// BMR con logica SEMPLICE
Color _getBmrColor({
  required double kcalTotali,
  required int bmr,
}) {
  return kcalTotali >= bmr
      ? Colors.green
      : Colors.redAccent;
}

// TDEE con logica a più colori
Color _getTdeeColor({
  required double kcalTotali,
  required int bmr,
  required int tdee,
}) {
  if (tdee <= 0) return Colors.grey;

  final int tdeeMinus500 = tdee - 500; // < deficit accettabile
  final int tdeePlus10 = (tdee * 1.10).round(); //leggero surplus
  final int tdeePlus20 = (tdee * 1.20).round(); //surplus massimo accettabile

  if (kcalTotali < bmr) return Colors.redAccent; // Minore del BMR(sotto valori minimi)
  if (kcalTotali < tdeeMinus500) return Colors.orange; // Arancio -> Tra BMR e TDEE - 500
  if (kcalTotali < tdee) return Colors.yellow; // Giallo -> Tra TDEE-500 e TDEE
  if (kcalTotali < tdeePlus10) return Colors.green; // Verde -> Tra TDEE e TDEE+10% (range ideale)
  if (kcalTotali < tdeePlus20) return Colors.yellow; // Giallo -> Tra TDEE+10/20%
  return Colors.red; // Rosso scuro -> Oltre TDEE + 20%
}



