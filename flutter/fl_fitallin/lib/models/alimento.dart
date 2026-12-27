class Alimento {
  final String nome;
  final double kcal;
  final double proteine;
  final double grassi;
  final double carboidrati;

  Alimento({
    required this.nome,
    required this.kcal,
    required this.proteine,
    required this.grassi,
    required this.carboidrati,
  });

  // Utile per converisone da formato JSON
  factory Alimento.fromJson(Map<String, dynamic> json) {
    return Alimento(
      nome: json['nome'],
      kcal: (json['kcal'] as num).toDouble(),
      proteine: (json['proteine'] as num).toDouble(),
      grassi: (json['grassi'] as num).toDouble(),
      carboidrati: (json['carboidrati'] as num).toDouble(),
    );
  }
}