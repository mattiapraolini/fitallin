import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/pasto_entity.dart';
import '../../providers/giorno_provider.dart';
import '../../services/repository/pasto_repository.dart';

class RiepilogoGiornaliero extends StatefulWidget {
  const RiepilogoGiornaliero({super.key});

  @override
  State<RiepilogoGiornaliero> createState() => _RiepilogoGiornalieroState();
}

class _RiepilogoGiornalieroState extends State<RiepilogoGiornaliero> {
  final PastoRepository repository = PastoRepository();
  final List<String> pasti = ['Colazione', 'Pranzo', 'Cena', 'Spuntino'];

  final Map<String, List<PastoEntity>> _pastiGiornalieri = {};
  final Set<int> _selezionati = {};

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _caricaTuttiIPasti();
  }

  Future<void> _caricaTuttiIPasti() async {
    final giornoProvider = Provider.of<GiornoProvider>(context, listen: false);
    final giorno = giornoProvider.giornoSelezionato;
    final dataString =
        "${giorno.year}-${giorno.month.toString().padLeft(2, '0')}-${giorno.day.toString().padLeft(2, '0')}";

    setState(() {
      _isLoading = true;
    });

    // Carica tutti i pasti della giornata
    final tuttiIPasti = await repository.getPastiByData(dataString);

    // Li divide per tipo
    final Map<String, List<PastoEntity>> nuoviPasti = {};
    for (final tipo in pasti) {
      nuoviPasti[tipo] = tuttiIPasti.where((p) => p.tipo == tipo).toList();
    }

    setState(() {
      _pastiGiornalieri
        ..clear()
        ..addAll(nuoviPasti);
      _isLoading = false;
    });
  }

  Future<void> _eliminaSelezionati() async {
    for (final id in _selezionati) {
      await repository.eliminaPasto(id);
    }
    _selezionati.clear();
    await _caricaTuttiIPasti();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Diario Pasti"),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 40.0, bottom: 10.0),
              child: Center(
                child: Text(
                  'Alimentazione',
                  style: TextStyle(
                    color: Color(0xFFF5F1D0), fontSize: 20, fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Lista dei pasti giornalieri
            ...pasti.map((tipo) {
              final listaPasti = _pastiGiornalieri[tipo] ?? [];

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tipo,
                      style: TextStyle(
                        color: Color(0xFFF5F1D0), fontSize: 18, fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),

                    if (listaPasti.isEmpty)
                      const Text(
                        "Nessun alimento inserito",
                        style: TextStyle(color: Colors.grey),
                      )
                    else
                      ListView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        shrinkWrap: true,
                        itemCount: listaPasti.length,
                        itemBuilder: (context, i) {
                          final pasto = listaPasti[i];
                          final isSelected = _selezionati.contains(pasto.id);

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: isSelected
                                ? const Color(0xFFFFF313)
                                : Colors.grey.withOpacity(0.3),
                            child: ListTile(
                              trailing: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    if (isSelected) {
                                      _selezionati.remove(pasto.id);
                                    } else {
                                      _selezionati.add(pasto.id!);
                                    }
                                  });
                                },
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.rectangle,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: const Color(0xFFD4CA00),
                                      width: 2,
                                    ),
                                    color: Colors.transparent,),
                                    child : isSelected
                                      ? const Icon(
                                      Icons.check,
                                      size: 20,
                                      color: Colors.black,
                                    )
                                      : null
                                ),
                              ),
                              title: Text(
                                pasto.descrizione,
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: isSelected ? Colors.black : Colors.yellow,

                                ),
                              ),
                              subtitle: Text(
                                "${pasto.calorie} kcal",
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              );
            }).toList(),

            const SizedBox(height: 20),

            // Bottone di eliminazione globale
            if (_selezionati.isNotEmpty)
              Center(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.delete),
                  label: Text("Elimina ${_selezionati.length} selezionati"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.yellow,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                  onPressed: () async {
                    await _eliminaSelezionati();
                    Navigator.pop(context, true);
                  },

                ),
              ),
          ],
        ),
      ),
    );
  }
}
