import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/goals_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../../providers/records_provider.dart';
import '../../../providers/stats_provider.dart';

class WeightGoalScreen extends StatefulWidget {
  const WeightGoalScreen({super.key});

  @override
  State<WeightGoalScreen> createState() => _WeightGoalScreenState();
}

class _WeightGoalScreenState extends State<WeightGoalScreen> {
  final TextEditingController _weightController = TextEditingController();
  bool _useDate = false;
  DateTime? _selectedDate;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final goals = Provider.of<GoalsProvider>(context, listen: false);
    final profile = Provider.of<ProfileProvider>(context, listen: false);
    final records = Provider.of<RecordsProvider>(context, listen: false);
    final stats = Provider.of<StatsProvider>(context, listen:false);

    if (records.isLoading) await records.loadRecords();
    await goals.loadGoals(profile, stats);

    setState(() {
      _weightController.text = goals.targetWeight?.toStringAsFixed(1) ?? '';
      _useDate = goals.targetDate != null;
      _selectedDate = goals.targetDate;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final goals = Provider.of<GoalsProvider>(context);
    final recordsProvider = Provider.of<RecordsProvider>(context);
    final statsProvider = Provider.of<StatsProvider>(context);
    final theme = Theme.of(context);
    final hasRecords = recordsProvider.records.isNotEmpty;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Obiettivo peso')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Obiettivo peso'),
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Card(
          color: theme.cardTheme.color,
          shape: theme.cardTheme.shape,
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "⚖️ Obiettivo peso",
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _weightController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: "Peso desiderato (kg)",
                    filled: true,
                    fillColor: theme.inputDecorationTheme.fillColor,
                    border: theme.inputDecorationTheme.border,
                    focusedBorder: theme.inputDecorationTheme.focusedBorder,
                    labelStyle: theme.inputDecorationTheme.labelStyle
                        ?.copyWith(color: Colors.white70),
                    contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
                ),
                Row(
                  children: [
                    Checkbox(
                      value: _useDate,
                      onChanged: (val) => setState(() => _useDate = val ?? false),
                      activeColor: theme.colorScheme.primary,
                    ),
                    Expanded(
                      child: Text(
                        "Sai anche per quando vuoi raggiungerlo?",
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: Colors.white),
                      ),
                    ),
                  ],
                ),
                if (_useDate)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate ?? DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),

                          builder: (context, child) {
                            final theme = Theme.of(context);

                            return Theme(
                              data: ThemeData.dark().copyWith(
                                // Sfondo dell’intero dialog del DatePicker
                                dialogBackgroundColor: theme.cardTheme.color,

                                // Schema dei colori
                                colorScheme: ColorScheme.dark(
                                  primary: theme.primaryColor,        // colore selezione giorno
                                  onPrimary: Colors.black,            // testo sopra giorno selezionato
                                  surface: theme.cardTheme.color!,    // sfondo calendario
                                  onSurface: const Color(0xFFF5F1D0), // testo giorni non selezionati
                                ),

                                // Stile bottoni OK / ANNULLA
                                textButtonTheme: TextButtonThemeData(
                                  style: TextButton.styleFrom(
                                    foregroundColor: theme.primaryColor,
                                  ),
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) setState(() => _selectedDate = picked);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 12),
                        decoration: BoxDecoration(
                          color: theme.inputDecorationTheme.fillColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.colorScheme.primary),
                        ),
                        child: Text(
                          _selectedDate != null
                              ? "${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}"
                              : "Seleziona una data",
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Center(
                  child: Column(
                    children: [
                      ElevatedButton.icon(
                        onPressed: hasRecords
                            ? () async {
                          final weightTarget =
                          double.tryParse(_weightController.text);
                          String? error;

                          if (!hasRecords) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    "Nessuna registrazione biometrica presente in 'Le mie misurazioni'."),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                            return;
                          }

                          if (weightTarget != null && weightTarget <= 0) {
                            error = "Il peso target deve essere maggiore di 0";
                          } else if (_useDate &&
                              _selectedDate != null &&
                              _selectedDate!.isBefore(DateTime.now())) {
                            error = "La data target non può essere passata";
                          }

                          if (error != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(error),
                                  backgroundColor: Colors.redAccent),
                            );
                            return;
                          }

                          final currentWeight = statsProvider.latestWeight;

                          await goals.setWeightGoal(
                            targetWeight: weightTarget,
                            targetDate: _useDate ? _selectedDate : null,
                            currentWeight: currentWeight,
                          );

                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                  Text("Obiettivo peso aggiornato ✅")),
                            );
                            Navigator.pop(context);
                          }
                        }
                            : null,
                        icon: const Icon(Icons.save),
                        label: const Text("Salva obiettivo peso"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                        ),
                      ),
                      if (!hasRecords)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            "⚠️ Devi registrare almeno un peso iniziale prima di poter impostare un obiettivo.",
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
