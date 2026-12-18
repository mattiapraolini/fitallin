import 'package:shared_preferences/shared_preferences.dart';
import '../models/profile_data.dart';

class ProfilePreferences {
  static const _keyName = 'name';
  static const _keyGender = 'gender';
  static const _keyAge = 'age';
  static const _keyLifestyle = 'lifestyle';

  Future<void> saveProfile(ProfileData profileData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyName, profileData.name);
    await prefs.setString(_keyGender, profileData.gender);
    await prefs.setInt(_keyAge, profileData.age);
    await prefs.setString(_keyLifestyle, profileData.lifestyle);
  }

  Future<ProfileData> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return ProfileData(
      name: prefs.getString(_keyName) ?? 'Non specificato',
      gender: prefs.getString(_keyGender) ?? 'Maschio',
      age: prefs.getInt(_keyAge) ?? 25,
      lifestyle: prefs.getString(_keyLifestyle) ?? 'Moderatamente attivo',
    );
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}


