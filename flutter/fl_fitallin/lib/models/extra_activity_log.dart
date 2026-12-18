class ExtraActivityLog {
  final int? id;
  final int exerciseId;
  final DateTime date;
  final int durationSeconds;
  final int? steps;
  final double? distanceKm;
  final int restSeconds;
  final DateTime? createdAt;


  ExtraActivityLog({
    this.id,
    required this.exerciseId,
    required this.date,
    required this.durationSeconds,
    this.steps,
    this.distanceKm,
    required this.restSeconds,
    this.createdAt,
  });

  // Utile per converisone e mappatura verso il DB
  Map<String, Object?> toMap() => {
    'id': id,
    'exerciseId': exerciseId,
    'date': DateTime(date.year, date.month, date.day).millisecondsSinceEpoch,
    'durationSeconds': durationSeconds,
    'restSeconds': restSeconds,
    'steps': steps,
    'distanceKm': distanceKm,
    'createdAt': createdAt?.millisecondsSinceEpoch,
  };

  // Utile per converisone e mappatura dal DB
  static ExtraActivityLog fromMap(Map<String, Object?> map) => ExtraActivityLog(
    id: map['id'] as int?,
    exerciseId: map['exerciseId'] as int,
    date: DateTime.fromMillisecondsSinceEpoch(map ['date'] as int),
    durationSeconds: map['durationSeconds'] as int,
    restSeconds: map['restSeconds'] as int,
    steps: map['steps'] as int?,
    distanceKm: (map['distanceKm'] as num?)?.toDouble(),
    createdAt: (map['createdAt'] as int?) != null ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int) : null,
  );
}