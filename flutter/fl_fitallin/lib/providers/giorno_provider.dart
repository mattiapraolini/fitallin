import 'package:flutter/material.dart';

class GiornoProvider with ChangeNotifier {
  // Giorno selezionato (di default oggi)
  DateTime _giornoSelezionato = DateTime.now();

  DateTime get giornoSelezionato => _giornoSelezionato;

  // Imposta un nuovo giorno selezionato
  void setGiornoSelezionato(DateTime nuovoGiorno) {
    _giornoSelezionato = nuovoGiorno;
    notifyListeners();
  }
}
