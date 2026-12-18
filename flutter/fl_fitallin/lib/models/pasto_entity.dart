class PastoEntity {
  int? id;
  String descrizione;
  int calorie;
  double carboidrati;
  double proteine;
  double grassi;
  String data; // esempio "2025-01-01"
  String tipo; // colazione, pranzo, cena, spuntino
  bool preferito;
  int frequenza;

  PastoEntity({
    this.id,
    required this.descrizione,
    required this.calorie,
    required this.carboidrati,
    required this.proteine,
    required this.grassi,
    required this.data,
    required this.tipo,
    this.preferito = false,
    this.frequenza = 0,
  });

  // Utile per converisone e mappatura verso il DB
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'descrizione': descrizione,
      'calorie': calorie,
      'carboidrati': carboidrati,
      'proteine': proteine,
      'grassi': grassi,
      'data': data,
      'tipo': tipo,
      'preferito': preferito ? 1 : 0,
      'frequenza': frequenza,
    };
    if (id != null) map['id'] = id;
    return map;
  }

  // Utile per converisone e mappatura dal DB
  factory PastoEntity.fromMap(Map<String, dynamic> map) => PastoEntity(
    id: map['id'] as int?,
    descrizione: map['descrizione'] as String,
    calorie: (map['calorie'] as num).toInt(),
    // (map['...'] as num).toDouble() per evitare errori di cast tra int e double
    carboidrati: (map['carboidrati'] as num).toDouble(),
    proteine: (map['proteine'] as num).toDouble(),
    grassi: (map['grassi'] as num).toDouble(),
    data: map['data'] as String,
    tipo: map['tipo'] as String,
    preferito: (map['preferito'] as int) == 1,
    frequenza: map['frequenza'] as int,
  );

  PastoEntity copyWith({
    int? id,
    String? descrizione,
    int? calorie,
    double? carboidrati,
    double? proteine,
    double? grassi,
    String? data,
    String? tipo,
    bool? preferito,
    int? frequenza,
  }) {
    return PastoEntity(
      id: id ?? this.id,
      descrizione: descrizione ?? this.descrizione,
      calorie: calorie ?? this.calorie,
      carboidrati: carboidrati ?? this.carboidrati,
      proteine: proteine ?? this.proteine,
      grassi: grassi ?? this.grassi,
      data: data ?? this.data,
      tipo: tipo ?? this.tipo,
      preferito: preferito ?? this.preferito,
      frequenza: frequenza ?? this.frequenza,
    );
  }
}


