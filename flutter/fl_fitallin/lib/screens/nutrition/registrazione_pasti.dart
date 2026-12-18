import '../../models/pasto_entity.dart';
import '../../providers/pasto_provider.dart';
import '../../providers/giorno_provider.dart';
import '../../providers/contatore_provider.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import "package:flutter/services.dart";


class RegistrazionePastiScreen extends StatefulWidget {
  final String tipoPasto;

  const RegistrazionePastiScreen({super.key, required this.tipoPasto});

  @override
  State<RegistrazionePastiScreen> createState() => _RegistrazionePastiScreenState();
}

class _RegistrazionePastiScreenState extends State<RegistrazionePastiScreen> {
  final descrizioneController = TextEditingController();
  final calorieController = TextEditingController();
  final carboController = TextEditingController();
  final proteineController = TextEditingController();
  final grassiController = TextEditingController();

  @override
  void dispose() {
    descrizioneController.dispose();
    calorieController.dispose();
    carboController.dispose();
    proteineController.dispose();
    grassiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color yellow3 = Color(0xFFD4CA00);
    const Color black = Colors.black;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Registrazione Pasti"),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Center(
                  child: Text(
                    widget.tipoPasto,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 20),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  color: Color(0xFFF9F4EE), //colorazione concorde con registrazionepasti.jpeg
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Column(
                      children: [
                        FractionallySizedBox(
                          widthFactor: 0.5,
                          child: Image.asset(
                            "assets/images/nutrition/registrazionepasti.jpeg",
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Registrazione Pasto",
                          style: GoogleFonts.roboto(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _buildLabel("Descrizione"),
                _buildTextField(controller: descrizioneController, hint: "Riguardante un pasto o singolo alimento"),
                _buildLabel("Calorie (kcal)"),
                _buildTextField(controller: calorieController, hint: "Digita valore calorico totale relativo", inputType: TextInputType.phone, inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
                _buildLabel("Carboidrati (g)"),
                _buildTextField(controller: carboController, hint: "Digita i carboidrati contenuti",  inputType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,3}'))]),
                _buildLabel("Proteine (g)"),
                _buildTextField(controller: proteineController, hint: "Digita le proteine contenuti",  inputType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,3}'))]),
                _buildLabel("Grassi (g)"),
                _buildTextField(controller: grassiController, hint: "Digita i grassi contenuti",  inputType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,3}'))]),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: yellow3,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _aggiungiPasto,
                    child: Text(
                      "Aggiungi",
                      style: GoogleFonts.roboto(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: black,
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

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 10.0, bottom: 4.0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType inputType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: controller,
      keyboardType: inputType,
      inputFormatters: inputFormatters,
      maxLines: 1,
      style: GoogleFonts.roboto(color: Colors.black),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.roboto(color: Colors.black),
        filled: true,
        fillColor: Color(0xFFF5F1D0),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF2A2925)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.black),
        ),
      ),
    );
  }

  void _aggiungiPasto() async {
    final descrizione = descrizioneController.text.trim();
    final calorie = int.tryParse(calorieController.text.trim()) ?? 0;
    // Si usa double.tryParse per accettare i decimali
    // .replaceAll(',', '.') serve a gestire l'uso dell virgola che viene sostituita dal punto
    final carbo = double.tryParse(carboController.text.trim().replaceAll(',', '.')) ?? 0.0;
    final proteine = double.tryParse(proteineController.text.trim().replaceAll(',', '.')) ?? 0.0;
    final grassi = double.tryParse(grassiController.text.trim().replaceAll(',', '.')) ?? 0.0;

    if (descrizione.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Inserisci una descrizione")),
      );
      return;
    }

    // Ottieni il giorno selezionato dal provider
    final giornoProvider = Provider.of<GiornoProvider>(context, listen: false);
    final data = giornoProvider.giornoSelezionato.toIso8601String().substring(0, 10);

    final nuovoPasto = PastoEntity(
        descrizione: descrizione,
        calorie: calorie,
        carboidrati: carbo,
        proteine: proteine,
        grassi: grassi,
        data: data,
        tipo: widget.tipoPasto,
        preferito: false,
        frequenza: 1,
        );


    // Usa il provider per inserire nel DB e aggiornare la lista
    final provider = Provider.of<PastoProvider>(context, listen: false);
    await provider.aggiungiPasto(nuovoPasto);

    // Usa il provider per aggiornare il contatore
    final contatoreProvider = Provider.of<ContatoreProvider>(context, listen: false);
    contatoreProvider.incrementa();


    // Esempio: PastoRepository().inserisciPasto(...)
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Pasto aggiunto")),
    );

    // Navigator.of(context).pop(); // torna indietro
    Navigator.pop(context, true);
  }
}

