import 'package:shared_preferences/shared_preferences.dart';

class DailyDietNotesPreferences {
  static final DailyDietNotesPreferences _instance = DailyDietNotesPreferences._internal();
  factory DailyDietNotesPreferences() => _instance;
  DailyDietNotesPreferences._internal();

  Future<void> saveNote(String day, String note) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('diet_note_$day', note);
  }

  Future<String?> getNote(String day) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('diet_note_$day');
  }
}


