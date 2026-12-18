import '../../providers/giorno_provider.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import "registrazione_pasti.dart";
import '../../providers/pasto_provider.dart';
import '../../models/pasto_entity.dart';
import 'package:provider/provider.dart';
import '../../providers/contatore_provider.dart';
import '../../providers/diet_provider.dart';

class RicercaPastiScreen extends StatefulWidget {
  final String tipoPasto;

  const RicercaPastiScreen({super.key, required this.tipoPasto});

  @override
  State<RicercaPastiScreen> createState() => _RicercaPastiScreenState();
}


class _RicercaPastiScreenState extends State<RicercaPastiScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final pastoProvider = Provider.of<PastoProvider>(context, listen: false);
      pastoProvider.caricaTuttiIPasti();
    });
  }

  String _searchQuery = '';
  Categoria _categoria = Categoria.frequenti;

  String _weekdayNameFromDate(DateTime d) {
    const names = [
      "Lunedì", "Martedì", "Mercoledì", "Giovedì",
      "Venerdì", "Sabato", "Domenica"
    ];
    return names[d.weekday - 1];
  }




  @override
  Widget build(BuildContext context) {
    final pastoProvider = Provider.of<PastoProvider>(context);
    final contatoreProvider = Provider.of<ContatoreProvider>(context);
    final giornoProvider = Provider.of<GiornoProvider>(context, listen: false);
    final dietProvider = Provider.of<DietProvider>(context, listen: false);

    // ───────────── COSTRUZIONE DATI DIETA ─────────────
    List<Map<String, dynamic>> dietaFoods = [];
    if (_categoria == Categoria.dieta) {
      final dayName = _weekdayNameFromDate(giornoProvider.giornoSelezionato);
      final allMeals = dietProvider.getOrderedMealsAndSnacks(dayName);

      for (var entry in allMeals) {
        final mealKey = entry.key;
        final mealData = entry.value;
        final foods = List<Map<String, dynamic>>.from(mealData['foods'] ?? []);

        final isSpuntino = mealKey.contains('|');
        final tipo = widget.tipoPasto.toLowerCase();

        if (tipo == "colazione" && mealKey == "Colazione" ||
            tipo == "pranzo" && mealKey == "Pranzo" ||
            tipo == "cena" && mealKey == "Cena" ||
            tipo.contains("spuntino") && isSpuntino) {
          for (var f in foods) {
            dietaFoods.add({
              "meal": mealKey,
              "name": f["name"],
              "quantity": f["quantity"],
              "kcal": f["kcal"],
              "proteine": f["proteine"],
              "grassi": f["grassi"],
              "carboidrati": f["carboidrati"],
            });
          }
        }
      }
    }

    // Recupero i pasti in base alla categoria
    List<PastoEntity> pastiDaVisualizzare;
    switch (_categoria) {
      case Categoria.recenti:
        pastiDaVisualizzare = pastoProvider.pasti;
        break;
      case Categoria.frequenti:
        pastiDaVisualizzare = pastoProvider.getFrequenti();
        break;
      case Categoria.preferiti:
        pastiDaVisualizzare = pastoProvider.getPreferiti();
        break;
      case Categoria.dieta:
        pastiDaVisualizzare = [];
        break;
    }

    // Applico filtro di ricerca
    final searchQuery = _searchQuery.toLowerCase();
    pastiDaVisualizzare = pastiDaVisualizzare
        .where((pasto) => pasto.descrizione.toLowerCase().contains(searchQuery))
        .toList();

    // Ordinamento

    switch (_categoria) {
      case Categoria.recenti:
      // Rimuovi duplicati (basandoti sulla descrizione)
        final descrizioniUniche = <String>{};
        pastiDaVisualizzare = pastiDaVisualizzare.where((pasto) {
          if (descrizioniUniche.contains(pasto.descrizione)) return false;
          descrizioniUniche.add(pasto.descrizione);
          return true;
        }).toList();

        // Ordina dal meno recente al più recente
        pastiDaVisualizzare.sort((a, b) {
          final da = DateTime.tryParse(a.data);
          final db = DateTime.tryParse(b.data);

          if (da != null && db != null) {
            final confrontoData = db.compareTo(da); // data più recente prima
            if (confrontoData != 0) return confrontoData;
          }

          // Se la data è uguale, ordina per id decrescente
          if (a.id != null && b.id != null) {
            final confrontoId = (b.id!).compareTo(a.id!);
            if (confrontoId != 0) return confrontoId;
          }

          // Se anche l'id è uguale, ordina per frequenza decrescente
          return b.frequenza.compareTo(a.frequenza);
        });
        break;
      case Categoria.frequenti:
        break;
      case Categoria.preferiti:
      final descrizioniUniche = <String>{};
      pastiDaVisualizzare = pastiDaVisualizzare.where((pasto) {
        if (descrizioniUniche.contains(pasto.descrizione)) return false;
        descrizioniUniche.add(pasto.descrizione);
        return true;
      }).toList();

      pastiDaVisualizzare.sort(
              (a, b) => a.descrizione.toLowerCase().compareTo(b.descrizione.toLowerCase()));
      break;

      case Categoria.dieta:
        break;
    }


    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Ricerca Pasti"),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titolo
                Center(
                  child: Text(
                    widget.tipoPasto,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 20),
                  ),
                ),
                const SizedBox(height: 8),

                // Contatore pasti
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Inseriti: ${contatoreProvider.contatore}",
                    style: GoogleFonts.smoochSans(
                      fontSize: 22,
                      color: Colors.yellow,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Pulsante aggiungi pasto
                SizedBox(
                  width: double.infinity,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FloatingActionButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                RegistrazionePastiScreen(tipoPasto: widget.tipoPasto),
                          ),
                        );
                      },
                      backgroundColor: Theme.of(context).primaryColor,
                      heroTag: "addPasto",
                      child: const Icon(Icons.add),
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                // Barra di ricerca
                TextField(
                  style: const TextStyle(
                    color: Colors.black,          // colore testo digitato
                    fontWeight: FontWeight.w600,
                  ),
                  cursorColor: Colors.black,       // colore cursore
                  decoration: InputDecoration(
                    hintText: "Cerca un pasto",
                    hintStyle: const TextStyle(color: Colors.black54), // colore hint
                    prefixIcon: const Icon(Icons.search, color: Colors.black54), // icona
                    filled: true,
                    fillColor: const Color(0xFFF5F1D0),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF2A2925)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF2A2925), width: 2),
                    ),
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
                const SizedBox(height: 15),

                // Bottoni Frequenti, Recenti, Preferiti
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildFilterButton("Frequenti", Categoria.frequenti),
                    _buildFilterButton("Recenti", Categoria.recenti),
                    _buildFilterButton("Preferiti", Categoria.preferiti),
                    _buildFilterButton("Dieta", Categoria.dieta)
                  ],
                ),
                const SizedBox(height: 15),

                if (_categoria == Categoria.dieta)
                  _buildDietaList(
                    Theme.of(context),
                    dietaFoods,
                    pastoProvider,
                    contatoreProvider,
                    giornoProvider,
                  )
                else
                  _buildPastiList(
                    pastiDaVisualizzare,
                    pastoProvider,
                    contatoreProvider,
                    giornoProvider,
                  ),

                // Bottone Fine
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD4CA00),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context, true);
                    },
                    child: Text(
                      "Fine",
                      style: GoogleFonts.roboto(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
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

  Widget _buildFilterButton(String text, Categoria cat) {
    final isSelected = _categoria == cat;
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Theme.of(context).primaryColor : Colors.grey.withOpacity(0.3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      onPressed: () {
        setState(() => _categoria = cat);
      },
      child: Text(
        text,
        style: GoogleFonts.roboto(
          fontWeight: FontWeight.bold,
          color: isSelected ? Colors.black : Colors.white,
        ),
      ),
    );
  }



  Widget _buildPastiList(
      List<PastoEntity> pastiDaVisualizzare,
      PastoProvider pastoProvider,
      ContatoreProvider contatoreProvider,
      GiornoProvider giornoProvider,
      ) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: pastiDaVisualizzare.length,
      itemBuilder: (context, index) {
        final pasto = pastiDaVisualizzare[index];
        return InkWell(
          key: ValueKey(pasto.id ?? pasto.descrizione),
          onTap: () async {
            final giorno = giornoProvider.giornoSelezionato.toIso8601String().substring(0, 10);

            final nuovoPasto = PastoEntity(
              descrizione: pasto.descrizione,
              calorie: pasto.calorie,
              carboidrati: pasto.carboidrati,
              proteine: pasto.proteine,
              grassi: pasto.grassi,
              data: giorno,
              tipo: widget.tipoPasto,
              preferito: pasto.preferito,
              frequenza: 1,
            );

            await pastoProvider.aggiungiPasto(nuovoPasto);

            final nuovaFrequenza = pasto.frequenza + 1;
            if (pasto.id != null) {
              await pastoProvider.aggiornaFrequenza(pasto.id!, nuovaFrequenza);
            }

            contatoreProvider.incrementa();
          },
          child: Card(
            margin: const EdgeInsets.symmetric(vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      pasto.descrizione,
                      style: GoogleFonts.roboto(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      pasto.preferito ? Icons.favorite : Icons.favorite_border,
                      color: pasto.preferito ? Colors.red : const Color(0xFFD4CA00),
                      size: 20,
                    ),
                    onPressed: () async {
                      final nuovoStato = !pasto.preferito;
                      if (pasto.id != null) {
                        await pastoProvider.aggiornaPreferitoPerDescrizione(pasto.descrizione, nuovoStato);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ───────────── LISTA DIETA ─────────────
  Widget _buildDietaList(
      ThemeData theme,
      List<Map<String, dynamic>> dietaFoods,
      PastoProvider pastoProvider,
      ContatoreProvider contatoreProvider,
      GiornoProvider giornoProvider) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: dietaFoods.length,
      itemBuilder: (context, index) {
        final food = dietaFoods[index];
        final name = food['name'] ?? '';
        final quantity = food['quantity'] ?? '100 g';
        final kcal = int.tryParse(food['kcal'].toString()) ?? 0;
        final prot = double.tryParse(food['proteine'].toString()) ?? 0.0;
        final fat = double.tryParse(food['grassi'].toString()) ?? 0.0;
        final carbs = double.tryParse(food['carboidrati'].toString()) ?? 0.0;
        final mealName = food['meal'] ?? '';

        String displayMeal = mealName.contains('|')
            ? mealName.split('|')[1]
            : mealName;

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          color: theme.cardTheme.color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: theme.cardTheme.elevation ?? 3,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                final giorno = giornoProvider.giornoSelezionato
                    .toIso8601String()
                    .substring(0, 10);

                final nuovoPasto = PastoEntity(
                  descrizione: "$displayMeal – $name ($quantity)",
                  calorie: kcal,
                  carboidrati: carbs,
                  proteine: prot,
                  grassi: fat,
                  data: giorno,
                  tipo: widget.tipoPasto,
                  preferito: false,
                  frequenza: 1,
                );

                await pastoProvider.aggiungiPasto(nuovoPasto);
                contatoreProvider.incrementa();

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      "\"$name\" aggiunto da $displayMeal ($quantity)",
                    ),
                  ),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "$displayMeal – $name",
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Quantità: $quantity",
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Kcal: ${kcal.toStringAsFixed(1)} | "
                        "P: ${prot.toStringAsFixed(1)} | "
                        "G: ${fat.toStringAsFixed(1)} | "
                        "C: ${carbs.toStringAsFixed(1)}",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}




enum Categoria { frequenti, preferiti, recenti, dieta }
