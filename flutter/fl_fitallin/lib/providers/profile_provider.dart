import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/profile_data.dart';
import '../services/profile_preferences.dart';

import 'dart:math';

class ProfileProvider extends ChangeNotifier {
  final ProfilePreferences _prefs = ProfilePreferences();

  // Inizializzato subito con valori di default
  ProfileData profileData = ProfileData.defaults();
  bool _isInitialized = false;

  ProfileData get userData => profileData;

  bool get isInitialized => _isInitialized;

  Future<void> loadProfile() async {
    profileData = await _prefs.loadProfile();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> updateName(String name) async {
    profileData.name = name;
    await _prefs.saveProfile(profileData);
    notifyListeners();
  }

  Future<void> updateGender(String gender) async {
    profileData.gender = gender;
    await _prefs.saveProfile(profileData);
    notifyListeners();
  }

  Future<void> updateAge(int age) async {
    profileData.age = age;
    await _prefs.saveProfile(profileData);
    notifyListeners();
  }

  Future<void> updateLifestyle(String lifestyle) async {
    profileData.lifestyle = lifestyle;
    await _prefs.saveProfile(profileData);
    notifyListeners();
  }

  Future<void> createProfile(ProfileData data) async {
    profileData = data;
    await _prefs.saveProfile(data);
    _isInitialized = true;
    notifyListeners();
  }

  // Getter utili per -> OBIETTIVI
  String get lifestyle => profileData.lifestyle;

  // Getter utili per -> STATISTICHE
  int get age => profileData.age;

  String get gender => profileData.gender;

  double get lifestyleFactor {
    switch (profileData.lifestyle.toLowerCase()) {
      case 'sedentario':
        return 1.2;
      case 'leggermente attivo':
        return 1.375;
      case 'molto attivo':
        return 1.725;
      case 'estremamente attivo':
        return 1.9;
      default:
        return 1.55; // 'moderatamente attivo'
    }
  }

  // Funzione per RESET PROFILO
  Future<void> resetProfile() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.clear(); // "Cancella" tutto(compreso onboarding)

    profileData = ProfileData.defaults();
    _isInitialized = false;

    notifyListeners();
  }

}


