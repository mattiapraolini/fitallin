import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/goals_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/records_provider.dart';
import '../../providers/stats_provider.dart';
import 'goals/water_goal_screen.dart';
import 'goals/weight_goal_screen.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    final goals = Provider.of<GoalsProvider>(context, listen: false);
    final profile = Provider.of<ProfileProvider>(context, listen: false);
    final records = Provider.of<RecordsProvider>(context, listen: false);
    final stats = Provider.of<StatsProvider>(context, listen: false);

    if (records.isLoading) await records.loadRecords();
    await goals.loadGoals(profile, stats);

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goals = Provider.of<GoalsProvider>(context);
    final targetWeight = goals.targetWeight;
    final targetDate = goals.targetDate;
    final autoMode = goals.autoMode;
    final waterGoal = goals.selectedGoal;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text("Obiettivi")),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('I miei obiettivi'),
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
      ),
      body: RefreshIndicator(
        onRefresh: _loadGoals,
        color: theme.colorScheme.primary,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _GoalTile(
              icon: Icons.water_drop_rounded,
              title: 'Obiettivo idrico',
              subtitle:
              '${waterGoal.toStringAsFixed(0)} ml (${autoMode ? "Automatico" : "Personalizzato"})',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const WaterGoalScreen()),
                ).then((_) => _loadGoals());
              },
            ),
            const SizedBox(height: 12),
            _GoalTile(
              icon: Icons.monitor_weight_rounded,
              title: 'Obiettivo di peso',
              subtitle: targetWeight != null
                  ? '${targetWeight.toStringAsFixed(1)} kg${targetDate != null ? " entro ${targetDate.day}/${targetDate.month}/${targetDate.year}" : ""}'
                  : 'Non impostato',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const WeightGoalScreen()),
                ).then((_) => _loadGoals());
              },
            ),
            const SizedBox(height: 24),
            // 🔹 qui potrai aggiungere in futuro altri obiettivi

            // DISCLAIMER
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                "I dati forniti automaticamente si basano sul tuo profilo e sulle tue misurazioni registrate. Assicurati di aver inserito tutti i valori necessari per permettere al sistema di calcolare correttamente gli obbiettivi.",
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.white60),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _GoalTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.cardTheme.color,
      elevation: theme.cardTheme.elevation ?? 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.primary, size: 30),
        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: theme.colorScheme.primary),
        onTap: onTap,
      ),
    );
  }
}

