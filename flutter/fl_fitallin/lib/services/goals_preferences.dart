import 'package:shared_preferences/shared_preferences.dart';

class GoalsPreferences {
  // ------------------------
  // Obiettivo acqua
  // ------------------------
  static const String keyAutoMode = 'goal_water_autoMode';
  static const String keyAutoValue = 'goal_water_autoValue';
  static const String keyCustomValue = 'goal_water_customValue';

  // ------------------------
  // Obiettivo peso
  // ------------------------
  static const String keyTargetWeight = 'goal_weight_target';
  static const String keyTargetDate = 'goal_weight_date';
  static const String keyCreationDate = 'goal_weight_creation';
  static const String keyStartWeight = 'goal_weight_start'; // nuovo

  /// ------------------------
  /// Acqua
  /// ------------------------
  Future<void> saveAutoMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyAutoMode, value);
  }

  Future<bool?> getAutoMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyAutoMode);
  }

  Future<void> saveAutoValue(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(keyAutoValue, value);
  }

  Future<double?> getAutoValue() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(keyAutoValue);
  }

  Future<void> saveCustomValue(double? value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value != null) {
      await prefs.setDouble(keyCustomValue, value);
    } else {
      await prefs.remove(keyCustomValue);
    }
  }

  Future<double?> getCustomValue() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(keyCustomValue);
  }

  /// ------------------------
  /// Peso
  /// ------------------------
  Future<void> saveTargetWeight(double? weight) async {
    final prefs = await SharedPreferences.getInstance();
    if (weight != null) {
      await prefs.setDouble(keyTargetWeight, weight);
    } else {
      await prefs.remove(keyTargetWeight);
    }
  }

  Future<double?> getTargetWeight() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(keyTargetWeight);
  }

  Future<void> saveTargetDate(DateTime? date) async {
    final prefs = await SharedPreferences.getInstance();
    if (date != null) {
      await prefs.setString(keyTargetDate, date.toIso8601String());
    } else {
      await prefs.remove(keyTargetDate);
    }
  }

  Future<DateTime?> getTargetDate() async {
    final prefs = await SharedPreferences.getInstance();
    final dateStr = prefs.getString(keyTargetDate);
    if (dateStr != null) {
      return DateTime.tryParse(dateStr);
    }
    return null;
  }

  Future<void> saveCreationDate(DateTime? date) async {
    final prefs = await SharedPreferences.getInstance();
    if (date != null) {
      await prefs.setString(keyCreationDate, date.toIso8601String());
    } else {
      await prefs.remove(keyCreationDate);
    }
  }

  Future<DateTime?> getCreationDate() async {
    final prefs = await SharedPreferences.getInstance();
    final dateStr = prefs.getString(keyCreationDate);
    if (dateStr != null) {
      return DateTime.tryParse(dateStr);
    }
    return null;
  }

  /// ------------------------
  /// Start weight
  /// ------------------------
  Future<void> saveStartWeight(double? weight) async {
    final prefs = await SharedPreferences.getInstance();
    if (weight != null) {
      await prefs.setDouble(keyStartWeight, weight);
    } else {
      await prefs.remove(keyStartWeight);
    }
  }

  Future<double?> getStartWeight() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(keyStartWeight);
  }

  /// ------------------------
  /// Cancella tutti i dati relativi agli obiettivi
  /// ------------------------
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyAutoMode);
    await prefs.remove(keyAutoValue);
    await prefs.remove(keyCustomValue);
    await prefs.remove(keyTargetWeight);
    await prefs.remove(keyTargetDate);
    await prefs.remove(keyCreationDate);
    await prefs.remove(keyStartWeight); // rimosso anche startWeight
  }
}
