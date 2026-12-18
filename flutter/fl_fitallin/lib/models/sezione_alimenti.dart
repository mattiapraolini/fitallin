import "alimento.dart";

class SezioneAlimenti {
  final String nomeSezione;
  final List<Alimento> alimenti;

  SezioneAlimenti({
    required this.nomeSezione,
    required this.alimenti,
  });

  // Utile per converisone da formato JSON
  factory SezioneAlimenti.fromJson(Map<String, dynamic> json) {
    return SezioneAlimenti(
      nomeSezione: json['nomeSezione'],
      alimenti: (json['alimenti'] as List)
          .map((e) => Alimento.fromJson(e))
          .toList(),
    );
  }
}