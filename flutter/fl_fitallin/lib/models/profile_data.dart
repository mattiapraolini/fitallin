class ProfileData {
  String name;
  String gender;
  int age;
  String lifestyle;

  ProfileData({
    required this.name,
    required this.gender,
    required this.age,
    required this.lifestyle,
  });

  // Informazioni utilizzate di default
  factory ProfileData.defaults() {
    return ProfileData(
      name: 'Non specificato',
      gender: 'Maschio',
      age: 25,
      lifestyle: 'Moderatamente attivo',
    );
  }
}
