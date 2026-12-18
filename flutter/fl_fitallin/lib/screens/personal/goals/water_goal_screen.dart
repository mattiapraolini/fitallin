import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/goals_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../../providers/records_provider.dart';
import '../../../providers/stats_provider.dart';

class WaterGoalScreen extends StatefulWidget {
  const WaterGoalScreen({super.key});

  @override
  State<WaterGoalScreen> createState() => _WaterGoalScreenState();
}

class _WaterGoalScreenState extends State<WaterGoalScreen> {
  bool autoMode = true;
  final TextEditingController _customController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final records = Provider.of<RecordsProvider>(context, listen: false);
    final profile = Provider.of<ProfileProvider>(context, listen: false);
    final goals = Provider.of<GoalsProvider>(context, listen: false);
    final stats = Provider.of<StatsProvider>(context, listen:false);

    if (records.isLoading) await records.loadRecords();
    await goals.loadGoals(profile, stats);

    // ✅ Calcola il valore automatico se autoMode è attivo
    final latestWeight = stats.latestWeight;
    if (latestWeight > 0) {
      goals.updateAutoWaterGoal(
        weight: latestWeight,
        lifestyle: profile.userData.lifestyle,
      );
    }

    setState(() {
      autoMode = goals.autoMode;
      _customController.text = goals.customValue?.toStringAsFixed(0) ?? '';
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final goals = Provider.of<GoalsProvider>(context);
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Obiettivo acqua')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Obiettivo idrico'),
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
                  "💧 Obiettivo idrico",
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                RadioListTile<bool>(
                  title: Text(
                    "Calcolato (basato sui tuoi dati)",
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
                  ),
                  value: true,
                  groupValue: autoMode,
                  activeColor: theme.colorScheme.primary,
                  subtitle: Text(
                    "${goals.autoValue.toStringAsFixed(0)} ml al giorno",
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
                  ),
                  onChanged: (value) => setState(() => autoMode = value!),
                ),
                RadioListTile<bool>(
                  title: Text(
                    "Personalizzato",
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
                  ),
                  value: false,
                  groupValue: autoMode,
                  activeColor: theme.colorScheme.primary,
                  onChanged: (value) => setState(() => autoMode = value!),
                  subtitle: AnimatedCrossFade(
                    firstChild: const SizedBox.shrink(),
                    secondChild: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextField(
                        controller: _customController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: "Inserisci obiettivo in ml",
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
                    ),
                    crossFadeState: autoMode
                        ? CrossFadeState.showFirst
                        : CrossFadeState.showSecond,
                    duration: const Duration(milliseconds: 300),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final customValue = double.tryParse(_customController.text);

                      if (!autoMode && (customValue == null || customValue <= 0)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Inserisci un valore acqua valido (>0)"),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }

                      await goals.setWaterGoal(
                        autoMode: autoMode,
                        autoValue: goals.autoValue,
                        customValue: customValue,
                      );

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Obiettivo acqua aggiornato ✅")),
                        );

                        // 🔙 Torna automaticamente alla schermata principale
                        Navigator.pop(context);
                      }
                    },
                    icon: const Icon(Icons.save),
                    label: const Text("Salva obiettivo acqua"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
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
