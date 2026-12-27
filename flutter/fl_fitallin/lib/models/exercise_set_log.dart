class ExerciseSetLog {
  final int? id;
  final int exerciseId;
  final DateTime date;
  final int setIndex;
  final int execSeconds;
  final int restSeconds;

  ExerciseSetLog({
    this.id,
    required this.exerciseId,
    required this.date,
    required this.setIndex,
    required this.execSeconds,
    required this.restSeconds,
  });

  // Utile per converisone e mappatura verso il DB
  Map<String, Object?> toMap() => {
    'id': id,
    'exerciseId': exerciseId,
    'date': DateTime(date.year, date.month, date.day).millisecondsSinceEpoch,
    'setIndex': setIndex,
    'execSeconds': execSeconds,
    'restSeconds': restSeconds,
  };

  // Utile per converisone e mappatura dal DB
  static ExerciseSetLog fromMap(Map<String, Object?> map) => ExerciseSetLog(
    id: map['id'] as int?,
    exerciseId: map['exerciseId'] as int,
    date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
    setIndex: map['setIndex'] as int,
    execSeconds: map['execSeconds'] as int,
    restSeconds: map['restSeconds'] as int,
  );
}