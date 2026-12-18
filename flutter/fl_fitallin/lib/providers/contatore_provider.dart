import 'package:flutter/material.dart';

class ContatoreProvider extends ChangeNotifier {
  int _contatore = 0;

  int get contatore => _contatore;

  void incrementa() {
    _contatore++;
    notifyListeners();
  }

  void reset() {
    _contatore = 0;
    notifyListeners();
  }
}