class PastoSuggerimento {
  final String descrizione;
  final int calorie;
  final String ultimaData; // la data dell’ultimo inserimento
  final int frequenza;
  final bool preferito;

  PastoSuggerimento({
    required this.descrizione,
    required this.calorie,
    required this.ultimaData,
    required this.frequenza,
    required this.preferito,
  });

  // Utile per converisone e mappatura dal DB
  factory PastoSuggerimento.fromMap(Map<String, dynamic> map) {
    return PastoSuggerimento(
      descrizione: map['descrizione'] as String,
      calorie: map['calorie'] as int,
      ultimaData: map['data'] as String,
      frequenza: map['frequenza'] as int,
      preferito: (map['preferito'] as int) == 1,
    );
  }
}