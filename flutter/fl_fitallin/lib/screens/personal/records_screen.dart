import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/record_data.dart';
import '../../providers/records_provider.dart';
import 'package:flutter/services.dart';

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _userWeightController = TextEditingController();
  final _userHeightController = TextEditingController();
  final _liftedWeightController = TextEditingController();
  final _waistController = TextEditingController();
  final _neckController = TextEditingController();
  final _hipController = TextEditingController();

  final List<String> _exercises = [
    'Squat',
    'Stacco da terra',
    'Distensioni su panca'
  ];
  String? _selectedExercise;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    Future.microtask(() => context.read<RecordsProvider>().loadRecords());
  }

  @override
  void dispose() {
    _tabController.dispose();
    _userWeightController.dispose();
    _userHeightController.dispose();
    _liftedWeightController.dispose();
    super.dispose();
  }
// ----------------------------
// Dialog Biometriche
// ----------------------------
  void _showBiometricDialog({RecordData? record}) {
    final provider = context.read<RecordsProvider>();

    // Popola i controller con eventuali valori esistenti
    _userWeightController.text = record?.userWeight?.toString() ?? '';
    _userHeightController.text = record?.userHeight?.toString() ?? '';
    _waistController.text = record?.waistCircumference?.toString() ?? '';
    _neckController.text = record?.neckCircumference?.toString() ?? '';
    _hipController.text = record?.hipCircumference?.toString() ?? '';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).cardTheme.color, // grigio scuro come cardTheme
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          record == null ? 'Nuove misure' : 'Modifica dati',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTextField(_userWeightController, 'Peso (kg)'),
              const SizedBox(height: 12),
              _buildTextField(_userHeightController, 'Altezza (cm)'),
              const SizedBox(height: 16),
              Divider(color: Colors.grey.shade600),
              const SizedBox(height: 8),
              Text(
                'I campi sottostanti sono facoltativi e necessari solo per misurazioni più precise nella tua sezione statistiche.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white70,
                  fontStyle: FontStyle.italic,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              _buildTextField(_waistController, 'Circonferenza vita (cm)'),
              const SizedBox(height: 12),
              _buildTextField(_neckController, 'Circonferenza collo (cm)'),
              const SizedBox(height: 12),
              _buildTextField(_hipController, 'Circonferenza fianchi (cm)'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('Annulla', style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final provider = context.read<RecordsProvider>();
              double? _num(String s) => double.tryParse(s.replaceAll(',', '.').trim());

              final weight = _num(_userWeightController.text);
              final height = _num(_userHeightController.text);
              final waist  = _num(_waistController.text);
              final neck   = _num(_neckController.text);
              final hip    = _num(_hipController.text);
              if ((weight == null || weight <= 0) && (height == null || height <= 0) && (waist == null && neck == null && hip == null)) {
                ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Inserisci almeno un valore valido.')),
                );
                return;
              }
              final rec = record?.copyWith(
                userWeight: weight,
                userHeight: height,
                waistCircumference: waist,
                neckCircumference: neck,
                hipCircumference: hip,
                exercise: null,              // biometrica
                date: DateTime.now(),
              ) ?? RecordData(
                userWeight: weight,
                userHeight: height,
                waistCircumference: waist,
                neckCircumference: neck,
                hipCircumference: hip,
                exercise: null,
                date: DateTime.now(),
              );
              try {
                if (record == null) {
                  await provider.addRecord(rec);
                } else {
                  await provider.updateRecord(rec);
                }
                if (mounted) Navigator.of(context).pop();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Errore salvataggio: $e')),
                );
              }
              },
            child: const Text('Salva'),
          ),
        ],
      ),
    );
  }

// ----------------------------
// Dialog Prestazionali
// ----------------------------
  void _showPerformanceDialog({RecordData? record}) {
    final provider = context.read<RecordsProvider>();

    _liftedWeightController.text = record?.liftedWeight?.toString() ?? '';
    _selectedExercise = record?.exercise;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).cardTheme.color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          record == null ? 'Nuova performance' : 'Modifica dati',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTextField(_liftedWeightController, 'Peso sollevato (kg)'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedExercise,
                dropdownColor: Theme.of(context).cardTheme.color,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Theme.of(context).inputDecorationTheme.fillColor,
                  labelText: 'Esercizio | 1-RM',
                  labelStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                  border: Theme.of(context).inputDecorationTheme.border,
                  focusedBorder: Theme.of(context).inputDecorationTheme.focusedBorder,
                ),
                items: _exercises
                    .map((e) => DropdownMenuItem(
                  value: e,
                  child: Text(e, style: Theme.of(context).textTheme.bodyMedium),
                ))
                    .toList(),
                onChanged: (val) => setState(() => _selectedExercise = val),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('Annulla', style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              if (_selectedExercise == null || _liftedWeightController.text.isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Seleziona esercizio e inserisci peso sollevato.'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              final liftedWeight = double.tryParse(_liftedWeightController.text) ?? 0.0;
              if (liftedWeight <= 0) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Il peso sollevato deve essere maggiore di 0.'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              final newRecord = record?.copyWith(
                liftedWeight: liftedWeight,
                exercise: _selectedExercise!,
                userWeight: null,
                userHeight: null,
              ) ??
                  RecordData(
                    liftedWeight: liftedWeight,
                    exercise: _selectedExercise!,
                    userWeight: null,
                    userHeight: null,
                    date: DateTime.now(),
                  );

              try {
                if (record == null) {
                  await provider.addRecord(newRecord);
                } else {
                  await provider.updateRecord(newRecord);
                }
                Navigator.of(dialogContext).pop();
              } catch (e) {
                print('Errore salvataggio misurazione prestazionale: $e');
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text('Errore durante il salvataggio: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Salva'),
          ),
        ],
      ),
    );
  }

  // Individua se la Biometrica è SEMPLICE o ACCURATA
  String _getRecordType(RecordData r) {
    return (r.waistCircumference != null && r.waistCircumference! > 0 &&
        r.neckCircumference  != null && r.neckCircumference!  > 0 &&
        r.hipCircumference   != null && r.hipCircumference!   > 0)
        ? 'Accurata'
        : 'Semplice';
  }

  Widget _buildTextField(TextEditingController controller, String label) {
    final theme = Theme.of(context);
    return TextField(
      controller: controller,
      style: theme.textTheme.bodyMedium,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: label,
        labelStyle: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
        filled: true,
        fillColor: theme.inputDecorationTheme.fillColor,
        border: theme.inputDecorationTheme.border,
        focusedBorder: theme.inputDecorationTheme.focusedBorder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecordsProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Le mie misurazioni'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Theme.of(context).scaffoldBackgroundColor, // fondo scuro come il resto dell'app
            child: TabBar(
              controller: _tabController,
              indicatorColor: Theme.of(context).primaryColor, // giallo
              labelColor: Theme.of(context).primaryColor, // etichette attive giallo
              unselectedLabelColor: Colors.white70, // etichette inattive chiare
              tabs: const [
                Tab(text: 'Biometriche'),
                Tab(text: 'Prestazionali'),
              ],
            ),
          ),
        ),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
        controller: _tabController,
        children: [
          _buildTabList(provider, true),
          _buildTabList(provider, false),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_tabController.index == 0) {
            _showBiometricDialog();
          } else {
            _showPerformanceDialog();
          }
        },
        backgroundColor: Theme.of(context).primaryColor,
        child: Icon(Icons.add, color: Theme.of(context).appBarTheme.foregroundColor),
      ),
    );
  }

  Widget _buildTabList(RecordsProvider provider, bool isBiometric) {
    final records =
    isBiometric ? provider.biometricRecords : provider.performanceRecords;

    if (records.isEmpty) {
      return const Center(
        child: Text(
          'Nessuna misurazione presente.',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: records.length,
      itemBuilder: (context, index) {
        final r = records[index];
        return Card(
          color: Theme.of(context).cardTheme.color,
          margin: const EdgeInsets.symmetric(vertical: 6),
          shape: Theme.of(context).cardTheme.shape,
          child: ListTile(
            title: Text(
              'Misurazione del ${r.date.toLocal().toString().split(".")[0]}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              isBiometric
                  ? '${_getRecordType(r)}\n'
                  'Peso: ${r.userWeight ?? '-'} kg\n'
                  'Altezza: ${r.userHeight ?? '-'} cm'
                  : '${r.exercise} - ${r.liftedWeight} kg',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.edit, color: Theme.of(context).primaryColor),
                  onPressed: () => isBiometric
                      ? _showBiometricDialog(record: r)
                      : _showPerformanceDialog(record: r),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async => await provider.deleteRecord(r.id!),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}


