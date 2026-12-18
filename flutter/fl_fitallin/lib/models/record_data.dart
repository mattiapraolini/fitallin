class RecordData {
  int? id;

  /// Peso corporeo dell’utente (kg)
  double? userWeight;

  /// Altezza dell’utente (cm)
  double? userHeight;

  /// Peso sollevato nell'esercizio massimale (kg)
  double? liftedWeight;

  /// Nome dell’esercizio (sarà null per record biometrici)
  String? exercise;

  /// Data della misurazione
  DateTime date;

  // Misurazioni opzionali aggiuntive:
  /// Circonferenza della vita dell’utente (cm)
  double? waistCircumference; // cm
  /// Circonferenza del collo dell’utente (cm)
  double? neckCircumference;  // cm
  /// Circonferenza ai fiachi dell’utente (cm)
  double? hipCircumference;   // cm

  RecordData({
    this.id,
    this.userWeight,
    this.userHeight,
    this.liftedWeight,
    this.exercise,
    required this.date,
    this.waistCircumference,
    this.neckCircumference,
    this.hipCircumference,
  });

  // Utile per converisone e mappatura verso il DB
  /// Crea una mappa per salvataggio (es. in database o StorageService)
  Map<String, dynamic> toMap() => {
    'id': id,
    'userWeight': userWeight,
    'userHeight': userHeight,
    'liftedWeight': liftedWeight,
    'exercise': exercise,
    'date': date.toIso8601String(),
    'waistCircumference': waistCircumference,
    'neckCircumference': neckCircumference,
    'hipCircumference': hipCircumference,
  };

  // Utile per converisone e mappatura dal DB
  /// Crea un oggetto RecordData da una mappa
  factory RecordData.fromMap(Map<String, dynamic> map) => RecordData(
    id: map['id'],
    userWeight: map['userWeight']?.toDouble(),
    userHeight: map['userHeight']?.toDouble(),
    liftedWeight: map['liftedWeight']?.toDouble(),
    exercise: map['exercise'],
    date: DateTime.parse(map['date']),
    waistCircumference: map['waistCircumference']?.toDouble(),
    neckCircumference: map['neckCircumference']?.toDouble(),
    hipCircumference: map['hipCircumference']?.toDouble(),
  );

  /// Crea una copia con valori aggiornati
  RecordData copyWith({
    int? id,
    double? userWeight,
    double? userHeight,
    double? liftedWeight,
    String? exercise,
    DateTime? date,
    double? waistCircumference,
    double? neckCircumference,
    double? hipCircumference,
  }) =>
      RecordData(
        id: id ?? this.id,
        userWeight: userWeight ?? this.userWeight,
        userHeight: userHeight ?? this.userHeight,
        liftedWeight: liftedWeight ?? this.liftedWeight,
        exercise: exercise ?? this.exercise,
        date: date ?? this.date,
        waistCircumference: waistCircumference ?? this.waistCircumference,
        neckCircumference: neckCircumference ?? this.neckCircumference,
        hipCircumference: hipCircumference ?? this.hipCircumference,
      );

  /// Determina se il record è "biometrico" (peso/altezza)
  bool get isBiometric =>
      (exercise == null || exercise!.isEmpty) &&
          ((userWeight != null && userWeight! > 0) ||
              (userHeight != null && userHeight! > 0));

  /// Determina se il record è "prestazionale" (esercizio massimale)
  bool get isPerformance =>
      exercise != null && exercise!.isNotEmpty && liftedWeight != null;
}