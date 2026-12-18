class MetCatalog {
  static const double gymGeneral = 5.5;
  static const double yoga = 3.0;
  static const double walk = 3.3;
  static const double runningLight = 7.0;
  static const double runningIntense = 10.0;
  static const double treadmill = 7.0;
}

// Restituisce il MET associato al nome esercizio
// (reattiva a maiuscole/minuscole e piccole varianti nel testo) 
double metForExercise(String name) {
  final n = name.toLowerCase().trim();

  // corsa leggera
  if (n == 'corsa leggera' ||
      n.contains('corsa leggera') ||
      (n.contains('running') && (n.contains('legger') || n.contains('light')))) {
    return MetCatalog.runningLight;
  }

  // corsa intensa
  if (n == 'corsa intensa' ||
      (n.contains('corsa') && (n.contains('intens') || n.contains('veloce'))) ||
      (n.contains('running') && (n.contains('intens') || n.contains('fast')))) {
    return MetCatalog.runningIntense;
  }

  // tapis-roulant
  if (n.contains('treadmill') || n.contains('tapis')) {
    return MetCatalog.treadmill;
  }

  // camminata
  if (n.contains('camminata') || n.contains('walk') || n.contains('cammino')) {
    return MetCatalog.walk;
  }

  // yoga
  if (n.contains('yoga')) {
    return MetCatalog.yoga;
  }

  // default: palestra generico
  return MetCatalog.gymGeneral;
}

// Restituisce valore del MET giornaliero
class DailyMet {
  final double totalMetMin;    // somma(MET_i * minuti_i)
  final double weightedMet;    // media ponderata sui minuti d'esecuzione
  const DailyMet({required this.totalMetMin, required this.weightedMet});
}

