import 'dart:convert';

class WorkoutRoutine {
  final int? id;
  final String name;
  final bool isCustom;
  final bool isFavourite;

  const WorkoutRoutine({
    this.id,
    required this.name,
    required this.isCustom,
    required this.isFavourite,
});

  WorkoutRoutine copyWith({
    int? id,
    String? name,
    bool? isCustom,
    bool? isFavourite,
  }) =>
      WorkoutRoutine(
        id: id ?? this.id,
        name: name ?? this.name,
        isCustom: isCustom ?? this.isCustom,
        isFavourite: isFavourite ?? this.isFavourite,
      );

  // Utile per converisone e mappatura dal DB
  factory WorkoutRoutine.fromRow(Map<String, Object?> r) => WorkoutRoutine(
    id: r['id'] as int?,
    name: (r['name'] as String?) ?? '',
    isCustom: ((r['isCustom'] as int?) ?? 0) == 1,
    isFavourite: ((r['isFavourite'] as int?) ?? 0) == 1,
  );

  Map<String, Object?> toRow() => {
    if(id != null) 'id': id, 'name': name, 'isCustom': isCustom, 'isFavourite': isFavourite ? 1:0
  };

  // Utile per converisone da formato JSON
  factory WorkoutRoutine.fromJson(Map<String, dynamic> json) =>
      WorkoutRoutine(
        id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
        name: (json['name'] as String?)?.trim() ?? '',
        isCustom: json['isCustom'] is bool ? json['isCustom'] as bool: (json['isCustom'] == 1),
        isFavourite: json['isFavourite'] is bool ? json['isFavourite'] as bool: (json['isFavourite'] == 1),
      );

  static List<WorkoutRoutine> listFromJson(String jsonString){
    final List<dynamic> data = json.decode(jsonString);
    return data.map((e) => WorkoutRoutine.fromJson(e as Map<String, dynamic>)).toList();
  }
}