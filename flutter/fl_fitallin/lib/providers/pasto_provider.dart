import 'package:flutter/material.dart';
import '../models/pasto_entity.dart';
import '../services/repository/pasto_repository.dart';

class PastoProvider extends ChangeNotifier {
  final PastoRepository _repository = PastoRepository();

  List<PastoEntity> _pasti = [];
  List<PastoEntity> get pasti => _pasti;

  // Carica TUTTI i pasti dal database (non solo per data)
  Future<void> caricaTuttiIPasti() async {
    _pasti = await _repository.getAllPasti(); // serve un metodo nel repo
    notifyListeners();
  }

  // Aggiunge un pasto e aggiorna la lista completa
  Future<void> aggiungiPasto(PastoEntity pasto) async {
    await _repository.inserisciPasto(pasto);
    await caricaTuttiIPasti();
  }

  // Aggiorna preferito nel DB e nella lista locale
  Future<void> aggiornaPreferito(int id, bool nuovoStato) async {
    await _repository.aggiornaPreferito(id, nuovoStato);
    final index = _pasti.indexWhere((p) => p.id == id);
    if (index != -1) {
      _pasti[index] = _pasti[index].copyWith(preferito: nuovoStato);
      notifyListeners();
    }
  }

  Future<void> aggiornaPreferitoPerDescrizione(String descrizione, bool nuovoStato) async {
    await _repository.aggiornaPreferitoPerDescrizione(descrizione, nuovoStato);

    for (var i = 0; i < _pasti.length; i++) {
      if (_pasti[i].descrizione == descrizione) {
        _pasti[i] = _pasti[i].copyWith(preferito: nuovoStato);
      }
    }

    notifyListeners();
  }

  // Aggiorna frequenza nel DB e nella lista locale
  Future<void> aggiornaFrequenza(int id, int nuovaFrequenza) async {
    await _repository.aggiornaFrequenza(id, nuovaFrequenza);
    final index = _pasti.indexWhere((p) => p.id == id);
    if (index != -1) {
      _pasti[index] = _pasti[index].copyWith(frequenza: nuovaFrequenza);
      notifyListeners();
    }
  }

  // Filtri locali presenti
  List<PastoEntity> getFrequenti() =>
      _pasti.where((p) => p.frequenza >= 3).toList();

  List<PastoEntity> getPreferiti() =>
      _pasti.where((p) => p.preferito).toList();
}
