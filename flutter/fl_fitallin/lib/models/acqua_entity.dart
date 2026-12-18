class AcquaEntity{
  final int? id;
  final String data;
  final double quantita;

  AcquaEntity({
    this.id,
    required this.data,
    required this.quantita
});

  // Utile per converisone e mappatura verso il DB
  Map<String, dynamic> toMap() {
    return{
      "id": id,
      "data": data,
      "quantita": quantita,
    };
  }

  // Utile per converisone e mappatura dal DB
  factory AcquaEntity.fromMap(Map<String, dynamic> map){
    return AcquaEntity(
        id: map["id"],
        data: map["data"],
        quantita: map["quantita"],
    );
  }
}
