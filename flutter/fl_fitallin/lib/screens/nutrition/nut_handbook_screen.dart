import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/sezione_alimenti.dart';

class NutHandbookScreen extends StatefulWidget {
  final bool selectionMode; // true se vogliamo selezionare un alimento
  final String? mealType;   // opzionale, utile per sapere a quale pasto aggiungere

  const NutHandbookScreen({super.key, this.selectionMode = false, this.mealType});

  @override
  State<NutHandbookScreen> createState() => _NutHandbookScreenState();
}

class _NutHandbookScreenState extends State<NutHandbookScreen> {
  List<SezioneAlimenti> _sezioni = [];

  @override
  void initState() {
    super.initState();
    _loadJson();
  }

  Future<void> _loadJson() async {
    final String jsonString =
    await rootBundle.loadString('assets/json/aliments.json');
    final List<dynamic> jsonData = json.decode(jsonString);
    setState(() {
      _sezioni = jsonData.map((e) => SezioneAlimenti.fromJson(e)).toList();
    });
  }

  /// 🔸 Determina l’icona in base alla sezione
  IconData _getIconForSection(String nomeSezione) {
    final lower = nomeSezione.toLowerCase();
    if (lower.contains('colazione') || lower.contains('merenda')) {
      return Icons.bakery_dining;
    } else if (lower.contains('primi') ||
        lower.contains('pane') ||
        lower.contains('pasta')) {
      return Icons.dinner_dining;
    } else if (lower.contains('secondi')) {
      return Icons.set_meal;
    } else if (lower.contains('verdura')) {
      return Icons.eco;
    } else if (lower.contains('frutta')) {
      return Icons.apple;
    } else if (lower.contains('legumi')) {
      return Icons.grain;
    } else if (lower.contains('condimenti')) {
      return Icons.water_drop;
    } else {
      return Icons.restaurant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Dizionario degli alimenti',
        ),
        centerTitle: true,
      ),
      body: _sezioni.isEmpty
          ? const Center(
        child: CircularProgressIndicator(color: Color(0xFFFFF313)),
      )
          : Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _sezioni.length,
              itemBuilder: (context, index) {
                final sezione = _sezioni[index];
                final sectionIcon = _getIconForSection(sezione.nomeSezione);

                return Card(
                  color: theme.cardTheme.color,
                  elevation: theme.cardTheme.elevation,
                  shape: theme.cardTheme.shape,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Theme(
                    data: theme.copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      collapsedShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      leading:
                      Icon(sectionIcon, color: theme.primaryColor, size: 30),
                      title: Text(
                        sezione.nomeSezione,
                        style: theme.textTheme.titleMedium!
                            .copyWith(fontWeight: FontWeight.bold),
                      ),
                      iconColor: theme.primaryColor,
                      collapsedIconColor: theme.primaryColor,
                      childrenPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      children: sezione.alimenti.map((alimento) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF2A2925),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              title: Text(
                                alimento.nome,
                                style: theme.textTheme.bodyLarge,
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(
                                  'Kcal: ${alimento.kcal} | P: ${alimento.proteine} | G: ${alimento.grassi} | C: ${alimento.carboidrati}',
                                  style: theme.textTheme.bodyMedium!.copyWith(
                                    color: Colors.grey.shade400,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              onTap: widget.selectionMode
                                  ? () {
                                Navigator.pop(context, alimento.nome);
                              }
                                  : null,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          ),
          // 🔸 Disclaimer discreto
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              'I valori nutrizionali sono indicativi, riferiti a 100g di alimento, possono variare. Consultare un professionista per esigenze specifiche.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall!.copyWith(
                color: Colors.grey.shade500,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
