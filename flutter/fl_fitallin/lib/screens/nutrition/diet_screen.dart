import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/diet_provider.dart';

class DietScreen extends StatefulWidget {
  const DietScreen({super.key});

  @override
  State<DietScreen> createState() => _DietScreenState();
}

class _DietScreenState extends State<DietScreen> {
  final List<String> weekdays = [
    "Lunedì",
    "Martedì",
    "Mercoledì",
    "Giovedì",
    "Venerdì",
    "Sabato",
    "Domenica"
  ];
  int currentDayIndex = DateTime.now().weekday - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<DietProvider>(context, listen: false)
          .loadMealsForDay(weekdays[currentDayIndex]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dietProvider = Provider.of<DietProvider>(context);

    final bool isToday = currentDayIndex == (DateTime.now().weekday - 1);

    void updateDay(int index) {
      setState(() => currentDayIndex = index);
      dietProvider.loadMealsForDay(weekdays[currentDayIndex]);
    }

    // ───────────── CARD PASTI PRINCIPALI ─────────────
    Widget buildMealCard(String mealName) {
      final mealData =
      dietProvider.getMealData(mealName, day: weekdays[currentDayIndex]);
      final foods =
      List<Map<String, dynamic>>.from(mealData["foods"] ?? <Map<String, dynamic>>[]);
      final mealTime = mealData["time"];

      return Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        color: theme.cardTheme.color,
        shape: theme.cardTheme.shape,
        elevation: theme.cardTheme.elevation,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          mealName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (mealTime != null)
                          GestureDetector(
                            onTap: () async {
                              await dietProvider.addOrUpdateMeal(
                                context,
                                mealName,
                                day: weekdays[currentDayIndex],
                                onlyUpdateTime: true,
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 4, horizontal: 10),
                              decoration: BoxDecoration(
                                color: theme.cardTheme.color?.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: theme.primaryColor.withOpacity(0.5),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    mealTime,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: theme.primaryColor,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.edit,
                                    size: 16,
                                    color: theme.primaryColor,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () => dietProvider.addOrUpdateMeal(
                        context, mealName, day: weekdays[currentDayIndex]),
                    color: theme.iconTheme.color,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: foods.isNotEmpty
                    ? foods.map((food) {
                  final name = food["name"] ?? "";
                  final qty = food["quantity"] ?? "";
                  final kcal = double.tryParse(food["kcal"].toString()) ?? 0.0;
                  final p = double.tryParse(food["proteine"].toString()) ?? 0.0;
                  final g = double.tryParse(food["grassi"].toString()) ?? 0.0;
                  final c = double.tryParse(food["carboidrati"].toString()) ?? 0.0;

                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          "$name${qty.isNotEmpty ? " – $qty" : ""} | "
                              "Kcal: ${kcal.toStringAsFixed(1)} | "
                              "P: ${p.toStringAsFixed(1)} | "
                              "G: ${g.toStringAsFixed(1)} | "
                              "C: ${c.toStringAsFixed(1)}",
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => dietProvider.removeFood(
                          day: weekdays[currentDayIndex],
                          meal: mealName,
                          foodName: name,
                        ),
                        color: theme.iconTheme.color,
                      ),
                    ],
                  );
                }).toList()
                    : [
                  Text("Nessun alimento aggiunto",
                      style: theme.textTheme.bodyMedium)
                ],
              ),
            ],
          ),
        ),
      );
    }

    // ───────────── CARD SPUNTINI ─────────────
    Widget buildSnackCard({
      required String displayName,
      required String internalKey,
      required List<Map<String, dynamic>> foods,
      required VoidCallback onAddFood,
    }) {
      return Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        color: theme.cardTheme.color?.withOpacity(0.85),
        shape: theme.cardTheme.shape,
        elevation: theme.cardTheme.elevation,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      displayName,
                      style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: onAddFood,
                    color: theme.iconTheme.color,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: foods.isNotEmpty
                    ? foods.map((food) {
                  final name = food["name"] ?? "";
                  final qty = food["quantity"] ?? "";
                  final kcal = double.tryParse(food["kcal"].toString()) ?? 0.0;
                  final p = double.tryParse(food["proteine"].toString()) ?? 0.0;
                  final g = double.tryParse(food["grassi"].toString()) ?? 0.0;
                  final c = double.tryParse(food["carboidrati"].toString()) ?? 0.0;

                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          "$name${qty.isNotEmpty ? " – $qty" : ""} | "
                              "Kcal: ${kcal.toStringAsFixed(1)} | "
                              "P: ${p.toStringAsFixed(1)} | "
                              "G: ${g.toStringAsFixed(1)} | "
                              "C: ${c.toStringAsFixed(1)}",
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => dietProvider.removeFood(
                          day: weekdays[currentDayIndex],
                          meal: internalKey,
                          foodName: name,
                        ),
                        color: theme.iconTheme.color,
                      ),
                    ],
                  );
                }).toList()
                    : [
                  Text("Nessun alimento aggiunto",
                      style: theme.textTheme.bodyMedium)
                ],
              ),
            ],
          ),
        ),
      );
    }

    // ───────────── COSTRUZIONE UI PRINCIPALE ─────────────
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text("La mia dieta")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ───────────── Barra giorno settimana ─────────────
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              decoration: BoxDecoration(
                color: theme.primaryColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    color: theme.appBarTheme.foregroundColor,
                    onPressed: () {
                      int newIndex = (currentDayIndex - 1 + weekdays.length) % weekdays.length;
                      updateDay(newIndex);
                    },
                  ),

                  // Titolo giorno: il colore cambia se è il giorno "oggi"
                  Expanded(
                    child: Center(
                      child: Text(
                        weekdays[currentDayIndex],
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          // usa rosso per il giorno corrente, altrimenti il colore normale della appbar
                          color: isToday ? Colors.redAccent : theme.appBarTheme.foregroundColor,
                        ),
                      ),
                    ),
                  ),

                  IconButton(
                    icon: const Icon(Icons.note),
                    color: theme.appBarTheme.foregroundColor,
                    onPressed: () => dietProvider.openDietNotes(context, weekdays[currentDayIndex]),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    color: theme.appBarTheme.foregroundColor,
                    onPressed: () {
                      int newIndex = (currentDayIndex + 1) % weekdays.length;
                      updateDay(newIndex);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // ───────────── Pulsante aggiunta spuntino ─────────────
            Builder(builder: (ctx) {
              final colTime =
              dietProvider.getMealTime("Colazione", day: weekdays[currentDayIndex]);
              final pranzoTime =
              dietProvider.getMealTime("Pranzo", day: weekdays[currentDayIndex]);
              final cenaTime =
              dietProvider.getMealTime("Cena", day: weekdays[currentDayIndex]);

              if (colTime != null && pranzoTime != null && cenaTime != null) {
                return SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      foregroundColor: theme.appBarTheme.foregroundColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () async {
                      await dietProvider.addSnack(
                          ctx, weekdays[currentDayIndex]);
                    },
                    child: const Text("Nuovo spuntino",
                        style: TextStyle(fontSize: 16)),
                  ),
                );
              }
              return const SizedBox.shrink();
            }),
            const SizedBox(height: 16),

            // ───────────── Pasti + Spuntini Ordinati ─────────────
            Consumer<DietProvider>(
              builder: (_, dietProvider, __) {
                final ordered =
                dietProvider.getOrderedMealsAndSnacks(weekdays[currentDayIndex]);

                return Column(
                  children: ordered.map((entry) {
                    final key = entry.key;
                    final value = entry.value;
                    final foods =
                    List<Map<String, dynamic>>.from(value["foods"] ?? []);
                    final isSnack = key.contains('|');

                    return isSnack
                        ? buildSnackCard(
                      displayName: key.split('|')[1],
                      internalKey: key,
                      foods: foods,
                      onAddFood: () async {
                        await dietProvider.addFoodToSnack(
                          context,
                          key,
                          day: weekdays[currentDayIndex],
                        );
                      },
                    )
                        : buildMealCard(key);
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

