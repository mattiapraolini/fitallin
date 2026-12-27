import 'package:fl_fitallin/screens/nutrition/riepilogo_giornaliero.dart';

import '../../models/acqua_entity.dart';
import '../../providers/goals_provider.dart';
import '../../providers/stats_provider.dart';
import '../../services/repository/acqua_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/repository/pasto_repository.dart';
import '../../util/nutrition_progress_color.dart';
import '../../widgets/nutrition/calendar_button.dart';
import '../../screens/nutrition/ricerca_pasti.dart';
import '../../providers/contatore_provider.dart';
import 'package:provider/provider.dart';
import '../../providers/giorno_provider.dart';

class DiarioPastiScreen extends StatefulWidget {
  const DiarioPastiScreen({super.key});

  @override
  State<DiarioPastiScreen> createState() => _DiarioPastiScreenState();
}

class _DiarioPastiScreenState extends State<DiarioPastiScreen> with SingleTickerProviderStateMixin{
  DateTime selectedDate = DateTime.now();

  late final AnimationController _lottieController;

  final AcquaRepository _acquaRepo = AcquaRepository();
  final PastoRepository _pastoRepo = PastoRepository();

  // Obiettivi e dati nutrizionali
  int obiettivoKcal = 2000;
  int obiettivoCarbo = 250;
  int obiettivoProteine = 120;
  int obiettivoGrassi = 70;

  int obiettivoColazione = 0;
  int obiettivoPranzo = 0;
  int obiettivoCena = 0;
  int obiettivoSpuntino = 0;

  // Acqua
  double acquaBevuta = 0.0;
  double obiettivoAcqua = 2000;
  double grandezzaBicchiere = 250;
  bool rimuoviModalita = false;

  // Pasti attuali
  int colazioneKcal = 0;
  int pranzoKcal = 0;
  int cenaKcal = 0;
  int spuntinoKcal = 0;

  double carb = 0;
  double proteine = 0;
  double grassi = 0;


  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this, duration: const Duration(seconds: 1));
    _caricaAcquaDB();
    _caricaPastiDB();
    WidgetsBinding.instance.addPostFrameCallback((_){
      Provider.of<ContatoreProvider>(context, listen: false).reset();
      _loadSharedPrefs();
    });

  }

  @override
  void dispose(){
    _lottieController.dispose();
    super.dispose();
  }


  Future<void> _caricaAcquaDB() async {
    String data = "${selectedDate.year}-${selectedDate.month}-${selectedDate.day}";
    double acquaSalvata = await _acquaRepo.getAcquaByData(data);
    setState(() {
      acquaBevuta = acquaSalvata;
    });
  }

  Future<void> _caricaPastiDB() async {
    String data = "${selectedDate.year.toString().padLeft(4,'0')}-${selectedDate.month.toString().padLeft(2,'0')}-${selectedDate.day.toString().padLeft(2,'0')}";

    // Totali giornalieri
    final totCarbo = await _pastoRepo.getCarboTotaliByData(data);
    final totProteine = await _pastoRepo.getProteineTotaliByData(data);
    final totGrassi = await _pastoRepo.getGrassiTotaliByData(data);

    // Kcal per tipo di pasto
    int colazione = 0, pranzo = 0, cena = 0, spuntino = 0;
    final pastiGiorno = await _pastoRepo.getPastiByData(data);
    for (var pasto in pastiGiorno) {
      switch (pasto.tipo) {
        case 'Colazione': colazione += pasto.calorie; break;
        case 'Pranzo': pranzo += pasto.calorie; break;
        case 'Cena': cena += pasto.calorie; break;
        case 'Spuntino': spuntino += pasto.calorie; break;
      }
    }

    setState(() {
      // Totali giornalieri
      carb = totCarbo;
      proteine = totProteine;
      grassi = totGrassi;

      // Kcal per pasto
      colazioneKcal = colazione;
      pranzoKcal = pranzo;
      cenaKcal = cena;
      spuntinoKcal = spuntino;
    });
  }


  Future<void> _loadSharedPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      obiettivoAcqua = prefs.getDouble("obiettivo_acqua") ?? 2000;
      grandezzaBicchiere = prefs.getDouble("grandezza_bicchiere") ?? 250;

    });
  }

  void _aggiungiAcqua() async {
    final goals = context.read<GoalsProvider>();
    final obiettivoAcqua = goals.selectedGoal; // in ml

    setState(() {
      if (!rimuoviModalita) {
        // Aggiunge acqua senza limiti
        acquaBevuta += grandezzaBicchiere;

        // Aggiorna DB
        String data = "${selectedDate.year}-${selectedDate.month}-${selectedDate.day}";
        _acquaRepo.upsert(AcquaEntity(data: data, quantita: acquaBevuta));

        // Avvia animazione
        _lottieController.forward(from: 0);

        // avviso se supera l'obiettivo
        if (acquaBevuta == obiettivoAcqua) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Hai raggiunto il tuo obiettivo idrico di oggi!"),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
      else{
        if (acquaBevuta > 0) {
          acquaBevuta -= grandezzaBicchiere;
          if (acquaBevuta < 0) acquaBevuta = 0.0;
          String data = "${selectedDate.year}-${selectedDate.month}-${selectedDate.day}";
          _acquaRepo.upsert(AcquaEntity(data: data, quantita: acquaBevuta));


          if (acquaBevuta > 0)
          {
            _lottieController.forward(from: 0);
          } else{
            _lottieController.value = 0.0;
          }
        }
        else{
          _lottieController.value = 0.0;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Nessuna quantità di acqua da togliere"),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }

    });
  }



  void _impostaAcqua() async {
    final TextEditingController bicchiereController =
    TextEditingController(text: grandezzaBicchiere.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardTheme.color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Ridimensiona bicchiere", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 20),),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 5),
            Text("Quantità aggiunta al click(ml): ", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14)),
            TextField(
              controller: bicchiereController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annulla", style: TextStyle(color: Colors.red),),
          ),

          TextButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              final nuovaGrandezza = double.tryParse(bicchiereController.text);
              if (nuovaGrandezza != null) {
                setState(() {
                  grandezzaBicchiere = nuovaGrandezza;
                });
                await prefs.setDouble("grandezza_bicchiere", nuovaGrandezza);
                Navigator.pop(context);
              }
            },
            child: const Text("Salva", style: TextStyle(color: Colors.black, backgroundColor: Colors.yellow)
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<GoalsProvider>();
    final obiettivoAcqua = goals.selectedGoal; // in ml
    final stats = context.watch<StatsProvider>();
    final bmr = stats.bmr;
    final tdee = stats.todayTdee > 0 ? stats.todayTdee.toInt() : 2000;

    obiettivoKcal = tdee;
    // Suddivisione proporzionale dei pasti
    obiettivoColazione = (obiettivoKcal * 0.20).toInt();
    obiettivoPranzo = (obiettivoKcal * 0.40).toInt();
    obiettivoCena = (obiettivoKcal * 0.30).toInt();
    obiettivoSpuntino = (obiettivoKcal * 0.10).toInt();

    // Macronutrienti
    obiettivoCarbo = ((obiettivoKcal * 0.50) / 4).toInt();
    obiettivoProteine = ((obiettivoKcal * 0.25) / 4).toInt();
    obiettivoGrassi = ((obiettivoKcal * 0.25) / 9).toInt();

    final double percentAcqua = (acquaBevuta / obiettivoAcqua).clamp(0.0, 1.0);
    final int kcalTotali = colazioneKcal + pranzoKcal + cenaKcal + spuntinoKcal;
    final double percentTotale = (kcalTotali / obiettivoKcal).clamp(0.0, 1.0);
    final Color colorTotale = getNutritionProgressColor(
      type: NutritionProgressType.tdee,
      kcalTotali: kcalTotali.toDouble(),
      bmr: bmr.toInt(),
      tdee: tdee.toInt(),
    );//colorazione modalità a più colori

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Diario Pasti"),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pulsante calendario
              Align(
                alignment: Alignment.centerRight,
                child: CalendarButton(
                  onDateSelected: (date) {
                    setState(() => selectedDate = date);
                    Provider.of<GiornoProvider>(context, listen: false).setGiornoSelezionato(date);
                    _caricaAcquaDB();
                    _caricaPastiDB();
                    _lottieController.value = 0.0;
                  },
                ),
              ),
              // Macronutrienti header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Macronutrienti", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 20)) ,
                  Text("${selectedDate.day}/${selectedDate.month}/${selectedDate.year}",
                      style: GoogleFonts.roboto(
                          fontSize: 16,
                          color: const Color(0xFFD4CA00),
                          fontWeight: FontWeight.bold))
                ],
              ),
              const SizedBox(height: 10),
              // CARD MACRONUTRIENTI
              Card(
                color: Theme.of(context).cardTheme.color,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [

                            CircularPercentIndicator(
                              radius: 70,
                              lineWidth: 10,
                              percent: percentTotale,
                              progressColor: colorTotale,
                              backgroundColor: Colors.black,
                              circularStrokeCap: CircularStrokeCap.round,
                            ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "${colazioneKcal + pranzoKcal + cenaKcal + spuntinoKcal}",
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 30),
                                ),
                                Text(
                                  "/$obiettivoKcal kcal",
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 1,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildMacroBar("Carboidrati", carb / obiettivoCarbo, "${carb.toStringAsFixed(3)} / $obiettivoCarbo g"),
                            const SizedBox(height: 10),
                            _buildMacroBar("Proteine", proteine / obiettivoProteine, "${proteine.toStringAsFixed(3)} / $obiettivoProteine g"),
                            const SizedBox(height: 10),
                            _buildMacroBar("Grassi", grassi / obiettivoGrassi, "${grassi.toStringAsFixed(3)} / $obiettivoGrassi g"),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Consumo acqua
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Acqua",
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 20)),
                  IconButton(
                    icon: const Icon(Icons.local_drink, size: 30),
                    color: Colors.lightBlue,
                    onPressed: _impostaAcqua,

                  ),
                ],
              ),
              const SizedBox(height: 10),
              // CARD ACQUA
              Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularPercentIndicator(
                        radius: 40,
                        lineWidth: 8,
                        percent: percentAcqua,
                        center: Lottie.asset(
                          "assets/json/water_level_indicator.json",
                          width: 70,
                          height: 70,
                          controller: _lottieController,
                        ),
                        progressColor: Colors.lightBlue,
                        backgroundColor: Colors.grey.shade300,
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 2,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Text("Acqua assunta",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text("${(acquaBevuta/1000).toStringAsFixed(3)} / ${(obiettivoAcqua/1000).toStringAsFixed(3)} Litri",
                            style: const TextStyle(color: Color(0xFFF1F1EB))),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Center(
                          child: GestureDetector(onLongPress: () {
                            setState(() => rimuoviModalita = !rimuoviModalita);
                            HapticFeedback.vibrate();
                          },
                            child: FloatingActionButton(
                              onPressed: _aggiungiAcqua,
                              backgroundColor: Colors.lightBlue,
                              mini: true,
                              heroTag: "addWater",
                              child: Icon(
                                rimuoviModalita ? Icons.remove : Icons.add,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),


              // CARD PASTI
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Pasti",
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 20),
                        ),
                        TextButton(
                          onPressed: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const RiepilogoGiornaliero()));
                            if (result == true) {
                              await _caricaPastiDB();
                              setState(() {});
                            }
                          },
                          child: Text(
                            "Inseriti",
                            style: GoogleFonts.roboto(
                              fontSize: 16,
                              color: const Color(0xFFD4CA00),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // COLAZIONE
                    _buildMealCard(
                      context,
                      title: "Colazione",
                      imagePath: "assets/images/nutrition/colazione1.jpeg",
                      currentKcal: colazioneKcal,
                      totalKcal: obiettivoColazione,
                      progress: colazioneKcal/ obiettivoColazione,
                    ),

                    // PRANZO
                    _buildMealCard(
                      context,
                      title: "Pranzo",
                      imagePath: "assets/images/nutrition/pranzo1.jpeg",
                      currentKcal: pranzoKcal,
                      totalKcal: obiettivoPranzo,
                      progress: pranzoKcal / obiettivoPranzo,
                    ),

                    // CENA
                    _buildMealCard(
                      context,
                      title: "Cena",
                      imagePath: "assets/images/nutrition/cena1.jpeg",
                      currentKcal: cenaKcal,
                      totalKcal: obiettivoCena,
                      progress: cenaKcal/ obiettivoCena,
                    ),

                    // SPUNTINO
                    _buildMealCard(
                      context,
                      title: "Spuntino",
                      imagePath: "assets/images/nutrition/spuntino1.jpeg",
                      currentKcal: spuntinoKcal,
                      totalKcal: obiettivoSpuntino,
                      progress: spuntinoKcal/ obiettivoSpuntino,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMacroBar(String label, double percent, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 16)),
        const SizedBox(height: 5),
        LinearPercentIndicator(
          lineHeight: 8,
          percent: percent.clamp(0.0, 1.0),
          backgroundColor: Colors.black,
          progressColor: Colors.yellow,
          barRadius: const Radius.circular(8),
        ),
        const SizedBox(height: 5),
        Text(value, style: GoogleFonts.roboto(color: Colors.white)),
      ],
    );
  }
  Widget _buildMealCard(BuildContext context, {
    required String title,
    required String imagePath,
    required int currentKcal,
    required int totalKcal,
    required double progress,
  }) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.grey[900],
      child: Container(
        height: 90,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            // Cerchio con immagine e progress bar
            Expanded(
              flex: 1,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 5,
                      color: const Color(0xFFD4CA00),
                      backgroundColor: Colors.black,
                    ),
                  ),
                  ClipOval(
                    child: Image.asset(
                      imagePath,
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
              ),
            ),

            // Testo centrale
            Expanded(
              flex: 3,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFFF1F1EB),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "$currentKcal / $totalKcal kcal",
                    style: const TextStyle(color: Color(0xFFF1F1EB)),
                  ),
                ],
              ),
            ),

            // Pulsante aggiungi
            Expanded(
              flex: 1,
              child: Center(
                child: FloatingActionButton(
                  onPressed: () async {
                    final contatoreProvider = Provider.of<ContatoreProvider>(context, listen: false);
                    contatoreProvider.reset();
                    // Navigazione dei bottoni (+) -> navigazione verso ricerca_pasti
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RicercaPastiScreen(tipoPasto: title),
                      ),
                    );

                    if (result == true) {
                      await _caricaPastiDB();
                      setState(() {});
                    }
                    },
                  backgroundColor: Theme.of(context).primaryColor,
                  mini: true,
                  heroTag: title,
                  child: const Icon(
                    Icons.add,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
