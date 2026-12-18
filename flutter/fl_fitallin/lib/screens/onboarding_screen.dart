import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/profile_data.dart';
import '../providers/profile_provider.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  static const routeName = '/onboarding';
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();

  // Step
  int _currentStep = 0; // 0=Genere, 1=Età, 2=Stile di vita

  // Dati
  String _gender = 'Maschio';
  int _age = 25;
  String _lifestyle = 'Moderatamente attivo';

  bool _loading = false;

  // Liste di opzioni
  final List<String> _genders = ['Maschio', 'Femmina'];
  final List<int> _ages = List.generate(100, (index) => index);
  final List<String> _lifestyles = [
    'Sedentario',
    'Leggermente attivo',
    'Moderatamente attivo',
    'Molto attivo',
    'Estremamente attivo',
  ];

  // Descrizioni + immagini stile di vita
  final Map<String, String> _descriptions = {
    'Sedentario': '''
    Poco o nessun esercizio fisico quotidiano.
    Passi la maggior parte del tempo seduto (es. lavoro da ufficio) e non svolgi attività sportive regolari.
    ''',
    'Leggermente attivo': '''
    Esegui attività fisica leggera da 1 a 3 volte a settimana oppure cammini/reggi un livello moderato di movimento giornaliero.
    ''',
    'Moderatamente attivo': '''
    Ti alleni da 3 a 5 volte a settimana o hai un lavoro che richiede movimento regolare (es. insegnante, commesso, infermiere).
    ''',
    'Molto attivo': '''
    Pratichi attività fisica intensa 6-7 giorni a settimana oppure hai un lavoro fisico impegnativo.
    ''',
    'Estremamente attivo': '''
    Attività fisica quotidiana ad alta intensità o lavoro fisicamente molto pesante (es. atleta, muratore, agricoltore).
    ''',
  };

  String _getImageForLifestyle(String lifestyle) {
    switch (lifestyle) {
      case 'Sedentario':
        return 'assets/images/onboarding/lifestyle0.png';
      case 'Leggermente attivo':
        return 'assets/images/onboarding/lifestyle1.png';
      case 'Moderatamente attivo':
        return 'assets/images/onboarding/lifestyle2.png';
      case 'Molto attivo':
        return 'assets/images/onboarding/lifestyle3.png';
      case 'Estremamente attivo':
        return 'assets/images/onboarding/lifestyle4.png';
      default:
        return 'assets/images/onboarding/lifestyle0.png';
    }
  }

  // Salvataggio finale
  Future<void> _submit() async {
    setState(() => _loading = true);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasCompletedOnboarding', true);

    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    final newProfile = ProfileData(
      name: 'Non specificato',
      gender: _gender,
      age: _age,
      lifestyle: _lifestyle,
    );
    await profileProvider.createProfile(newProfile);

    setState(() => _loading = false);

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(HomeScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.bodyMedium?.color ?? Colors.white;
    final dropdownBg = const Color(0xFF2A2925);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Benvenuto su FitAllIn'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                'Configura il tuo profilo iniziale',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),

              // Barra di avanzamento
              _buildStepIndicator(),
              const SizedBox(height: 40),

              // Contenuto step corrente
              Expanded(
                child: _buildStepContent(dropdownBg, textColor),
              ),

              const SizedBox(height: 20),

              // Pulsante Avanti / Conferma
              ElevatedButton(
                onPressed: () {
                  if (_currentStep < 2) {
                    setState(() => _currentStep++);
                  } else {
                    _submit();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFF313),
                  foregroundColor: const Color(0xFF1F1E1B),
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _currentStep < 2 ? 'Avanti' : 'Conferma e continua',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // INDICATORE VISIVO DEGLI STEP (3 puntini animati)
  // =====================================================
  Widget _buildStepIndicator() {
    const int totalSteps = 3;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        final bool isActive = index == _currentStep;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 6),
          width: isActive ? 18 : 10,
          height: isActive ? 18 : 10,
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFFFF313) : Colors.grey.shade600,
            shape: BoxShape.circle,
          ),
        );
      }),
    );
  }

  // =====================================================
  // CONTENUTO DEGLI STEP
  // =====================================================
  Widget _buildStepContent(Color dropdownBg, Color textColor) {
    switch (_currentStep) {
      case 0:
        return _buildDropdownContainer(
          title: 'Genere',
          child: _styledDropdown<String>(
            value: _gender,
            items: _genders.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _gender = val);
            },
            dropdownBg: dropdownBg,
            textColor: textColor,
          ),
          dropdownBg: dropdownBg,
          textColor: textColor,
        );

      case 1:
        return _buildDropdownContainer(
          title: 'Età',
          child: _styledDropdown<int>(
            value: _age,
            items: _ages.map((a) => DropdownMenuItem(value: a, child: Text(a.toString()))).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _age = val);
            },
            dropdownBg: dropdownBg,
            textColor: textColor,
          ),
          dropdownBg: dropdownBg,
          textColor: textColor,
        );

    // Stile di vita con immagine + descrizione
      case 2:
        return Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: dropdownBg,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 6)],
              ),
              child: ListTile(
                title: Text(
                  'Stile di vita',
                  style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.w500),
                ),
                trailing: _styledDropdown<String>(
                  value: _lifestyle,
                  items: _lifestyles.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _lifestyle = val);
                  },
                  dropdownBg: dropdownBg,
                  textColor: textColor,
                ),
              ),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: Image.asset(
                      _getImageForLifestyle(_lifestyle),
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _descriptions[_lifestyle] ?? '',
                    style: TextStyle(color: textColor, fontSize: 14, height: 1.4),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildDropdownContainer({
    required String title,
    required Widget child,
    required Color dropdownBg,
    required Color textColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: dropdownBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 6)],
      ),
      child: ListTile(
        title: Text(
          title,
          style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.w500),
        ),
        trailing: child,
      ),
    );
  }

  DropdownButton<T> _styledDropdown<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?) onChanged,
    required Color dropdownBg,
    required Color textColor,
  }) {
    return DropdownButton<T>(
      value: value,
      dropdownColor: dropdownBg,
      style: TextStyle(color: textColor),
      underline: const SizedBox(),
      borderRadius: BorderRadius.circular(12),
      items: items,
      onChanged: onChanged,
      // Limita l’altezza massima del menu (circa 5 elementi)
      menuMaxHeight: 260,
    );
  }
}
