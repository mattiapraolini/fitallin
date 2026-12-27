import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../screens/nutrition/nut_handbook_screen.dart';
import '../services/diet_service.dart';
import '../services/daily_diet_notes_preferences.dart';
import '../models/alimento.dart';

class DietProvider extends ChangeNotifier {
  final DietService _dietService = DietService();
  final DailyDietNotesPreferences _notesPrefs = DailyDietNotesPreferences();

  // giorno -> pasto/spuntino -> {"foods": List<Map<String,dynamic>>, "time": String?}
  Map<String, Map<String, Map<String, dynamic>>> _dietData = {};

  // Lookup per alimenti e valori nutrizionali
  final Map<String, Alimento> _alimentiLookup = {};

  DietProvider() {
    List<String> days = [
      "Lunedì",
      "Martedì",
      "Mercoledì",
      "Giovedì",
      "Venerdì",
      "Sabato",
      "Domenica"
    ];
    for (var day in days) {
      _dietData[day] = {
        "Colazione": {"foods": <Map<String, dynamic>>[], "time": null},
        "Pranzo": {"foods": <Map<String, dynamic>>[], "time": null},
        "Cena": {"foods": <Map<String, dynamic>>[], "time": null},
      };
    }

    // Caricamento asincrono dopo inizializzazione
    Future.microtask(() async {
      await _loadAlimentsJson();
      await loadAllFromDB();
    });
  }

  // Caricamento degli alimenti dal JSON
  Future<void> _loadAlimentsJson() async {
    final String jsonString =
    await rootBundle.loadString('assets/json/aliments.json');
    final List<dynamic> jsonData = json.decode(jsonString);
    for (var section in jsonData) {
      for (var a in section['alimenti']) {
        final alimento = Alimento.fromJson(a);
        _alimentiLookup[alimento.nome] = alimento;
      }
    }
  }

  // Calcolo i valori nutrizionali relativi
  Map<String, double> _calculateNutrition(String foodName, String quantityWithUnit) {
    final alimento = _alimentiLookup[foodName];
    if (alimento == null) return {"kcal": 0, "proteine": 0, "grassi": 0, "carboidrati": 0};

    final parts = quantityWithUnit.split(' ');
    double qty = double.tryParse(parts[0]) ?? 0;
    final unit = parts.length > 1 ? parts[1] : 'g';

    double factor = 1.0;
    if (unit == 'g') factor = qty / 100.0;
    else if (unit == 'ml') factor = qty / 100.0;
    else if (unit == 'pz') factor = qty * 100 / 100.0;
    else if (unit == 'qt') factor = qty * 250 / 100.0;

    return {
      "kcal": alimento.kcal * factor,
      "proteine": alimento.proteine * factor,
      "grassi": alimento.grassi * factor,
      "carboidrati": alimento.carboidrati * factor,
    };
  }

  // Accesso ai pasti principali
  Map<String, dynamic> getMealData(String meal, {String? day}) {
    String d = day ?? getTodayWeekday();
    return _dietData[d]?[meal] ?? {"foods": <Map<String, dynamic>>[], "time": null};
  }

  String? getMealTime(String meal, {String? day}) {
    return getMealData(meal, day: day)["time"];
  }

  // Dialog per le quantità
  Future<String?> _askQuantityDialog(BuildContext context, String foodName, {String? initialQuantity}) async {
    double initialQty = 100;
    String initialUnit = 'g';

    if (initialQuantity != null && initialQuantity.isNotEmpty) {
      final parts = initialQuantity.split(' ');
      initialQty = double.tryParse(parts[0]) ?? 100;
      if (parts.length > 1) initialUnit = parts[1];
    }

    final controller = TextEditingController(text: initialQty.toString());
    String selectedUnit = initialUnit;

    return await showDialog<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            backgroundColor: Theme.of(context).cardTheme.color,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text('Quantità per $foodName', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            content: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    style: Theme.of(context).textTheme.bodyMedium,
                    decoration: InputDecoration(
                      labelText: 'Quantità',
                      filled: true,
                      fillColor: Theme.of(context).inputDecorationTheme.fillColor,
                      border: Theme.of(context).inputDecorationTheme.border,
                      focusedBorder: Theme.of(context).inputDecorationTheme.focusedBorder,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: selectedUnit,
                  dropdownColor: Theme.of(context).cardTheme.color,
                  items: ['g', 'ml', 'pz', 'qt'].map((u) => DropdownMenuItem(
                    value: u,
                    child: Text(u, style: Theme.of(context).textTheme.bodyMedium),
                  )).toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => selectedUnit = value);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annulla')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  final qtyText = controller.text.trim();
                  if (qtyText.isEmpty) return;
                  Navigator.pop(ctx, '$qtyText $selectedUnit');
                },
                child: const Text('Salva'),
              ),
            ],
          ),
        );
      },
    );
  }

  String _determineSnackType(String snackTime, String colazione, String pranzo, String cena) {
    int toMinutes(String t) {
      final parts = t.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    }

    final snackMins = toMinutes(snackTime);
    final pranzoMins = toMinutes(pranzo);
    return snackMins < pranzoMins ? "AM" : "PM";
  }

  // Aggiunta/Modifica del pasto principale
  Future<void> addOrUpdateMeal(
      BuildContext context,
      String meal, {
        String? day,
        bool onlyUpdateTime = false,
      }) async {
    String d = day ?? getTodayWeekday();
    final currentMeal = getMealData(meal, day: d);

    // TimePicker per PASTI
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: currentMeal["time"] != null
          ? TimeOfDay(
        hour: int.parse((currentMeal["time"] as String).split(':')[0]),
        minute: int.parse((currentMeal["time"] as String).split(':')[1]),
      )
          : TimeOfDay.now(),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: ThemeData.dark().copyWith(
            dialogBackgroundColor: theme.cardTheme.color, // sfondo scuro
            colorScheme: ColorScheme.dark(
              primary: theme.primaryColor,       // giallo selezione
              onPrimary: Colors.black,           // testo sopra selezione gialla
              surface: theme.cardTheme.color!,   // sfondo picker
              onSurface: const Color(0xFFF5F1D0), // numeri non selezionati chiari
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: theme.primaryColor, // OK/ANNULLA giallo
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (pickedTime == null) return;

    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final String mealTime = '${twoDigits(pickedTime.hour)}:${twoDigits(pickedTime.minute)}';

    if (onlyUpdateTime) {
      currentMeal["time"] = mealTime;
      await _dietService.updateMealTime(d, meal, mealTime);
      _dietData[d]![meal] = currentMeal;
      notifyListeners();
      return;
    }

    // Selezione dell'alimento
    final selectedFood = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => NutHandbookScreen(selectionMode: true, mealType: meal)),
    );
    if (selectedFood == null || selectedFood.isEmpty) return;

    // Quantità (preimposta se già è presente)
    final existingFood = (currentMeal["foods"] as List<Map<String, dynamic>>?)
        ?.firstWhere((f) => f["name"] == selectedFood, orElse: () => {});
    final quantity = await _askQuantityDialog(context, selectedFood, initialQuantity: existingFood?["quantity"]);
    if (quantity == null || quantity.isEmpty) return;

    // Calcolo dei valori nutrizionali
    final nutrition = _calculateNutrition(selectedFood, quantity);

    // Salvataggio nel DB
    await _dietService.addFood(
      d,
      meal,
      selectedFood,
      foodQuantity: quantity,
      mealTimeIso: mealTime,
    );

    // Aggiornamento della memoria
    (currentMeal["foods"] as List<Map<String, dynamic>>).add({
      "name": selectedFood,
      "quantity": quantity,
      "kcal": nutrition["kcal"],
      "proteine": nutrition["proteine"],
      "grassi": nutrition["grassi"],
      "carboidrati": nutrition["carboidrati"],
    });
    currentMeal["time"] = mealTime;
    _dietData[d]![meal] = currentMeal;
    notifyListeners();
  }

  // Aggiunta per lo spuntino
  Future<void> addSnack(BuildContext context, String day) async {
    final colTime = _dietData[day]?["Colazione"]?["time"];
    final pranzoTime = _dietData[day]?["Pranzo"]?["time"];
    final cenaTime = _dietData[day]?["Cena"]?["time"];

    if (colTime == null || pranzoTime == null || cenaTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Imposta prima gli orari di Colazione, Pranzo e Cena")));
      return;
    }

    // TimePicker per SPUNTINI
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: ThemeData.dark().copyWith(
            dialogBackgroundColor: theme.cardTheme.color,
            colorScheme: ColorScheme.dark(
              primary: theme.primaryColor,
              onPrimary: Colors.black,
              surface: theme.cardTheme.color!,
              onSurface: const Color(0xFFF5F1D0),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: theme.primaryColor),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;

    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final String timeLabel = '${twoDigits(picked.hour)}:${twoDigits(picked.minute)}';
    final DateTime now = DateTime.now();
    final DateTime snackDateTime = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
    final String snackTimeIso = snackDateTime.toIso8601String();

    final snackType = _determineSnackType(timeLabel, colTime, pranzoTime, cenaTime);

    final selectedFood = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => NutHandbookScreen(selectionMode: true, mealType: snackType)),
    );
    if (selectedFood == null || selectedFood.isEmpty) return;

    final snackEntry = _dietData[day]!["$snackType|Spuntino $timeLabel"];
    final existingFood = (snackEntry?["foods"] as List<Map<String, dynamic>>?)
        ?.firstWhere((f) => f["name"] == selectedFood, orElse: () => {});

    final quantity = await _askQuantityDialog(context, selectedFood, initialQuantity: existingFood?["quantity"]);
    if (quantity == null || quantity.isEmpty) return;

    final nutrition = _calculateNutrition(selectedFood, quantity);
    final snackName = 'Spuntino $timeLabel';

    await _dietService.addSnack(
      day,
      snackType,
      selectedFood,
      foodQuantity: quantity,
      snackName: snackName,
      snackTimeIso: snackTimeIso,
    );

    _dietData[day]!.putIfAbsent("$snackType|$snackName",
            () => {"foods": <Map<String, dynamic>>[], "time": snackTimeIso});
    final snackEntryUpdated = _dietData[day]!["$snackType|$snackName"];
    if (snackEntryUpdated != null) {
      (snackEntryUpdated["foods"] as List<Map<String, dynamic>>).add({
        "name": selectedFood,
        "quantity": quantity,
        "kcal": nutrition["kcal"],
        "proteine": nutrition["proteine"],
        "grassi": nutrition["grassi"],
        "carboidrati": nutrition["carboidrati"],
      });
    }

    notifyListeners();
  }

  // Aggiunta alimento ad uno spuntino esistente
  Future<void> addFoodToSnack(BuildContext context, String snackKey, {required String day}) async {
    final parts = snackKey.split('|');
    if (parts.length < 2) return;
    final mealType = parts[0];
    final snackName = parts.sublist(1).join('|');

    final selectedFood = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => NutHandbookScreen(selectionMode: true, mealType: snackName)),
    );
    if (selectedFood == null || selectedFood.isEmpty) return;

    final snackEntry = _dietData[day]![snackKey];
    final existingFood = (snackEntry?["foods"] as List<Map<String, dynamic>>?)
        ?.firstWhere((f) => f["name"] == selectedFood, orElse: () => {});

    final quantity = await _askQuantityDialog(context, selectedFood, initialQuantity: existingFood?["quantity"]);
    if (quantity == null || quantity.isEmpty) return;

    final nutrition = _calculateNutrition(selectedFood, quantity);

    await _dietService.addSnack(
      day,
      mealType,
      selectedFood,
      foodQuantity: quantity,
      snackName: snackName,
      snackTimeIso: DateTime.now().toIso8601String(),
    );

    _dietData[day]!.putIfAbsent(snackKey,
            () => {"foods": <Map<String, dynamic>>[], "time": DateTime.now().toIso8601String()});
    final snackEntryUpdated = _dietData[day]![snackKey];
    if (snackEntryUpdated != null) {
      (snackEntryUpdated["foods"] as List<Map<String, dynamic>>).add({
        "name": selectedFood,
        "quantity": quantity,
        "kcal": nutrition["kcal"],
        "proteine": nutrition["proteine"],
        "grassi": nutrition["grassi"],
        "carboidrati": nutrition["carboidrati"],
      });
    }

    notifyListeners();
  }

  // Rimozione dell'alimento
  Future<void> removeFood({required String day, required String meal, required String foodName}) async {
    String? snackName;
    String mealType = meal;

    if (meal.contains('|')) {
      final parts = meal.split('|');
      mealType = parts[0];
      snackName = parts.sublist(1).join('|');
    }

    await _dietService.removeFood(day, mealType, foodName, snackName: snackName);

    final mealEntry = _dietData[day]?[meal];
    if (mealEntry != null) {
      (mealEntry["foods"] as List<Map<String, dynamic>>).removeWhere((food) => food["name"] == foodName);
    }

    if ((mealEntry?["foods"] as List<Map<String, dynamic>>?)?.isEmpty ?? true) {
      _dietData[day]?.remove(meal);
    }

    notifyListeners();
  }

  // Gestione per NOTE GIORNALIERE
  void openDietNotes(BuildContext context, String day) async {
    final theme = Theme.of(context);
    final currentNote = await _notesPrefs.getNote(day) ?? '';
    final controller = TextEditingController(text: currentNote);

    await showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Note per $day",
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              maxLines: 4,
              style: theme.textTheme.bodyMedium,
              decoration: InputDecoration(
                filled: true,
                fillColor: theme.inputDecorationTheme.fillColor,
                border: theme.inputDecorationTheme.border,
                focusedBorder: theme.inputDecorationTheme.focusedBorder,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primaryColor,
                  foregroundColor: theme.appBarTheme.foregroundColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  _notesPrefs.saveNote(day, controller.text);
                  Navigator.pop(context);
                },
                child: const Text("Salva"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Utility (imposta attuale giorno della settimana)
  String getTodayWeekday() {
    int weekday = DateTime.now().weekday;
    List<String> days = ["Lunedì", "Martedì", "Mercoledì", "Giovedì", "Venerdì", "Sabato", "Domenica"];
    return days[weekday - 1];
  }

  // Caricamento dal DB
  Future<void> loadMealsForDay(String day) async {
    try {
      final mealsFromDB = await _dietService.getMealsForDay(day);
      final snacksFromDB = await _dietService.getGroupedSnacksForDay(day);

      // Mantiene eventuali pasti principali già presenti, altrimenti crea vuoti
      final Map<String, Map<String, dynamic>> combined = _dietData[day] ?? {};
      for (var meal in ["Colazione", "Pranzo", "Cena"]) {
        combined.putIfAbsent(meal, () => {"foods": <Map<String, dynamic>>[], "time": null});
      }

      // Funzione helper per convertire (le quantità) in String
      String normalizeQuantity(dynamic quantity) {
        if (quantity == null) return "100 g";

        // Se è già una stringa, verifichiamo se ha un'unità valida
        if (quantity is String) {
          // Se contiene lettere (es. "g", "ml", "pz", "qt") la lasciamo invariata
          if (quantity.contains(RegExp(r'[a-zA-Z]'))) return quantity.trim();
          // Altrimenti aggiungiamo "g" di default
          return "${quantity.trim()} g";
        }

        // Se è un numero (int o double)
        if (quantity is num) {
          final q = quantity % 1 == 0 ? quantity.toInt() : quantity;
          return "$q g";
        }

        // Fallback di sicurezza
        return quantity.toString();
      }

      // Aggiorna i pasti principali con dati dal DB
      mealsFromDB.forEach((key, data) {
        final foods = List<Map<String, dynamic>>.from(data["foods"] ?? []);
        for (var food in foods) {
          final quantity = normalizeQuantity(food["quantity"]);
          final nutrition = _calculateNutrition(food["name"] ?? "", quantity);

          // Conversione sicura dei campi in stringhe
          food["name"] = food["name"]?.toString() ?? "";
          food["quantity"] = quantity;
          food["kcal"] = nutrition["kcal"].toString();
          food["proteine"] = nutrition["proteine"].toString();
          food["grassi"] = nutrition["grassi"].toString();
          food["carboidrati"] = nutrition["carboidrati"].toString();
        }

        combined[key] = {
          "foods": foods,
          "time": data["time"],
        };
      });

      // Aggiorna gli spuntini
      snacksFromDB.forEach((key, data) {
        final foods = List<Map<String, dynamic>>.from(data["foods"] ?? []);
        for (var food in foods) {
          final quantity = normalizeQuantity(food["quantity"]);
          final nutrition = _calculateNutrition(food["name"] ?? "", quantity);

          // Conversione sicura dei campi in stringhe
          food["name"] = food["name"]?.toString() ?? "";
          food["quantity"] = quantity;
          food["kcal"] = nutrition["kcal"].toString();
          food["proteine"] = nutrition["proteine"].toString();
          food["grassi"] = nutrition["grassi"].toString();
          food["carboidrati"] = nutrition["carboidrati"].toString();
        }

        combined[key] = {
          "foods": foods,
          "time": data["time"],
        };
      });

      _dietData[day] = combined;
      notifyListeners();
    } catch (e, stack) {
      // Stampa log ma non bloccare il caricamento
      debugPrint("Errore caricando la dieta per $day: $e");
      debugPrintStack(stackTrace: stack);
    }
  }


  Future<void> loadAllFromDB() async {
    List<String> days = [
      "Lunedì",
      "Martedì",
      "Mercoledì",
      "Giovedì",
      "Venerdì",
      "Sabato",
      "Domenica"
    ];

    for (var day in days) {
      try {
        // Inizializza il giorno se non esiste
        _dietData.putIfAbsent(day, () => {
          "Colazione": {"foods": <Map<String, dynamic>>[], "time": null},
          "Pranzo": {"foods": <Map<String, dynamic>>[], "time": null},
          "Cena": {"foods": <Map<String, dynamic>>[], "time": null},
        });

        await loadMealsForDay(day);
      } catch (e, stack) {
        debugPrint("Errore caricando la dieta per $day: $e");
        debugPrintStack(stackTrace: stack);
      }
    }
  }

  List<MapEntry<String, Map<String, dynamic>>> getOrderedMealsAndSnacks(String day) {
    final allEntries = <MapEntry<String, Map<String, dynamic>>>[];

    _dietData[day]?.forEach((key, value) {
      final foods = List<Map<String, dynamic>>.from(value["foods"] ?? []);
      for (var food in foods) {
        final quantity = food["quantity"] ?? "100 g";
        final nutrition = _calculateNutrition(food["name"]?.toString() ?? "", quantity.toString());

        // Conversione in stringhe, coerente con loadMealsForDay
        food["name"] = food["name"]?.toString() ?? "";
        food["quantity"] = quantity.toString();
        food["kcal"] = nutrition["kcal"].toString();
        food["proteine"] = nutrition["proteine"].toString();
        food["grassi"] = nutrition["grassi"].toString();
        food["carboidrati"] = nutrition["carboidrati"].toString();
      }


      final newMealData = Map<String, dynamic>.from(value);
      newMealData["foods"] = foods;

      allEntries.add(MapEntry(key, newMealData));
    });

    // Ordina pasti principali e spuntini
    allEntries.sort((a, b) {
      final fixedOrder = ["Colazione", "Pranzo", "Cena"];
      if (!a.key.contains('|') && !b.key.contains('|')) {
        return fixedOrder.indexOf(a.key).compareTo(fixedOrder.indexOf(b.key));
      }
      final t1 = a.value["time"];
      final t2 = b.value["time"];
      if (t1 == null && t2 == null) return 0;
      if (t1 == null) return 1;
      if (t2 == null) return -1;
      DateTime parseTime(String t) {
        if (t.contains('T')) return DateTime.parse(t);
        final parts = t.split(':');
        final now = DateTime.now();
        return DateTime(now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
      }
      return parseTime(t1).compareTo(parseTime(t2));
    });

    return allEntries;
  }
}

