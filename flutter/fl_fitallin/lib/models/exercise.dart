import 'dart:convert';

class Exercise {
  final int? id;
  final String name;
  final String muscleGroup;
  final String description;
  final String? imageUri;
  final String? gifUri;
  final bool isCustom;
  final int? recovery;

  Exercise({
    this.id,
    required this.name,
    required this.muscleGroup,
    required this.description,
    this.imageUri,
    this.gifUri,
    this.recovery,
    this.isCustom = false,
  });

  // Utile per converisone da formato JSON
  factory Exercise.fromJson(Map<String, dynamic> json) =>
      Exercise(
        id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
        name: (json['name'] as String?)?.trim() ?? '',
        muscleGroup: (json['muscleGroup'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        imageUri: json['imageUri'] as String?,
        gifUri: json['gifUri'] as String?,
        recovery: json['recovery'] is int ? json['recovery'] : int.tryParse(json['recovery']?.toString() ?? ''),
        isCustom: json['isCustom'] is bool ? json['isCustom'] as bool: (json['isCustom'] == 1),
      );

  static List<Exercise> listFromJson(String jsonString) {
    final List<dynamic> data = json.decode(jsonString);
    return data.map((e) => Exercise.fromJson(e as Map<String, dynamic>)).toList();
  }

  Exercise copyWith({
    int? id,
    String? name,
    String? muscleGroup,
    String? description,
    String? imageUri,
    String? gifUri,
    bool? isCustom,
    int? recovery,
}) {
    return Exercise(
      id: id ?? this.id,
      name: name ?? this.name,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      description: description ?? this.description,
      imageUri: imageUri ?? this.imageUri,
      gifUri: gifUri ?? this.gifUri,
      isCustom: isCustom ?? this.isCustom,
      recovery: recovery ?? this.recovery,
    );

  }
}
