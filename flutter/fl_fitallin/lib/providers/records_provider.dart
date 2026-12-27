import 'package:flutter/foundation.dart';
import '../models/record_data.dart';
import '../services/repository/records_repository.dart';

class RecordsProvider extends ChangeNotifier {
  final _storage = RecordsRepository();

  List<RecordData> _records = [];
  bool _isLoading = false;

  List<RecordData> get records => _records;
  bool get isLoading => _isLoading;

  // Getter per tipi di record
  // Record biometrici (peso, altezza(, opzionali)]
  List<RecordData> get biometricRecords =>
      _records.where((r) => r.isBiometric).toList();

  // Record prestazionali (massimali, esercizi)
  List<RecordData> get performanceRecords =>
      _records.where((r) => r.isPerformance).toList();

  // Record con peso valido (fallback per null)
  List<RecordData> get validWeightRecords =>
      _records.where((r) => (r.userWeight ?? 0) > 0).toList();

  List<RecordData> get weightRecords => validWeightRecords;

  // Caricamento / Salvataggio
  Future<void> loadRecords() async {
    _isLoading = true;
    notifyListeners();

    final data = await _storage.loadRecords();
    _records = data;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addRecord(RecordData record) async {
    final inserted = await _storage.insertRecord(record);
    _records.add(inserted);
    notifyListeners();
  }

  Future<void> updateRecord(RecordData updated) async {
    final index = _records.indexWhere((r) => r.id == updated.id);
    if (index != -1) {
      await _storage.updateRecord(updated);
      _records[index] = updated;
      notifyListeners();
    }
  }

  Future<void> deleteRecord(int id) async {
    await _storage.deleteRecord(id);
    _records.removeWhere((r) => r.id == id);
    notifyListeners();
  }
}
