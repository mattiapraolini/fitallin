import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/profile_provider.dart';

import '../../util/app_reset.dart';


class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with TickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();

  final List<String> _genders = ['Maschio', 'Femmina'];
  final List<int> _ages = List.generate(100, (index) => index);
  final List<String> _lifestyles = [
    'Sedentario',
    'Leggermente attivo',
    'Moderatamente attivo',
    'Molto attivo',
    'Estremamente attivo',
  ];

  String? _selectedLifestyle;
  bool _showLifestyleInfo = false; // default: NON mostra l'info

  void _showSnack() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Preferenze salvate'), duration: Duration(seconds: 1)),
    );
  }

  @override
  void initState() {
    super.initState();
    // Carica i dati dal provider all'avvio
    final provider = context.read<ProfileProvider>();
    provider.loadProfile().then((_) {
      _nameController.text = provider.profileData.name;

      // Sincronizza lo stile di vita selezionato col profilo caricato (inizializzazione)
      setState(() {
        _selectedLifestyle = provider.profileData.lifestyle;
      });

      setState(() {}); // forza il rebuild dopo il caricamento
    });

    // Salva automaticamente il nome quando cambia
    _nameController.addListener(() async {
      final provider = context.read<ProfileProvider>();
      await provider.updateName(_nameController.text);
    });
  }

  // ---------- DESCRIZIONI + IMMAGINI (stesso contenuto dell'onboarding) ----------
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
  // ------------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfileProvider>(
      builder: (context, provider, _) {
        if (!provider.isInitialized) {
          // mostra loader finché i dati non sono pronti
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile = provider.profileData;
        final textColor = Theme.of(context).textTheme.bodyMedium?.color ?? Colors.white;
        final dropdownBg = const Color(0xFF2A2925);

        // Se per qualsiasi motivo non c'è ancora un _selectedLifestyle (es. primo build), inizializza da profile
        if (_selectedLifestyle == null) {
          _selectedLifestyle = profile.lifestyle;
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Il mio profilo')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  child: const Icon(Icons.person, size: 70, color: Colors.grey),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _nameController,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    labelText: 'Il tuo nome utente',
                    labelStyle: TextStyle(color: textColor.withOpacity(0.8)),
                    filled: true,
                    fillColor: dropdownBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onEditingComplete: () {
                    _showSnack();
                    FocusScope.of(context).unfocus();
                  },
                ),
                const SizedBox(height: 32),
                // ---------- SETTINGS CON DROPDOWN ----------
                Container(
                  decoration: BoxDecoration(
                    color: dropdownBg,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 6)],
                  ),
                  child: Column(
                    children: [
                      _buildSettingTile(
                        title: 'Genere',
                        trailing: styledDropdown<String>(
                          value: profile.gender,
                          items: _genders
                              .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (val) async {
                            if (val != null) {
                              await provider.updateGender(val);
                              _showSnack();
                            }
                          },
                          dropdownBg: dropdownBg,
                          textColor: textColor,
                        ),
                      ),
                      _divider(),
                      _buildSettingTile(
                        title: 'Età',
                        trailing: styledDropdown<int>(
                          value: profile.age,
                          items: _ages
                              .map((a) => DropdownMenuItem(value: a, child: Text(a.toString())))
                              .toList(),
                          onChanged: (val) async {
                            if (val != null) {
                              await provider.updateAge(val);
                              _showSnack();
                            }
                          },
                          dropdownBg: dropdownBg,
                          textColor: textColor,
                        ),
                      ),
                      _divider(),
                      // ---------- STILE DI VITA: titolo sopra + dropdown sotto con icona ----------
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Stile di vita',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Riga con dropdown + icona info
                            Row(
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                // Dropdown ALLARGATO
                                Expanded(
                                  child: styledDropdown<String>(
                                    value: profile.lifestyle,
                                    items: _lifestyles
                                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                                        .toList(),
                                    onChanged: (val) async {
                                      if (val != null) {
                                        await provider.updateLifestyle(val);
                                        _showSnack();

                                        setState(() {
                                          _selectedLifestyle = val;
                                          _showLifestyleInfo = true;
                                        });
                                      }
                                    },
                                    dropdownBg: dropdownBg,
                                    textColor: textColor,
                                  ),
                                ),

                                const SizedBox(width: 12),

                                // Icona info Stile di vita
                                Tooltip(
                                  message: 'Mostra informazioni',
                                  child: IconButton(
                                    icon: Icon(
                                      _showLifestyleInfo ? Icons.info : Icons.info_outline,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _showLifestyleInfo = !_showLifestyleInfo;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ---------- CARD INFORMATIVA ESPANDIBILE ----------
                // Mostra la card solo se _showLifestyleInfo == true e c'è una selezione valida
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  child: (_showLifestyleInfo && _selectedLifestyle != null)
                      ? _buildLifestyleInfoCard(_selectedLifestyle!, dropdownBg, textColor)
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 20),
                // ----------------------------------------------------

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.delete_forever),
                  label: const Text("Elimina dati profilo"),
                  onPressed: () async {
                    final theme = Theme.of(context);
                    final textColor = theme.textTheme.bodyMedium!.color;

                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        backgroundColor: Colors.grey.shade900,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: Text(
                          "Sei sicuro di voler resettare completamente l'app?",
                          style: theme.textTheme.titleMedium,
                        ),
                        content: Text(
                          "L'operazione è irreversibile, tutti i dati saranno persi.",
                          style: theme.textTheme.bodyMedium,
                        ),
                        actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(
                              "Annulla",
                              style: TextStyle(color: theme.primaryColor),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text(
                              "Conferma",
                              style: TextStyle(color: Colors.redAccent),
                            ),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await AppReset.resetApp(context: context);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Widget che costruisce la card informativa per lo stile di vita
  Widget _buildLifestyleInfoCard(String lifestyle, Color bg, Color textColor) {
    final imagePath = _getImageForLifestyle(lifestyle);
    final description = _descriptions[lifestyle] ?? '';

    return Card(
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 6,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            // header con nome + pulsante chiudi
            Row(
              children: [
                Expanded(
                  child: Text(
                    lifestyle,
                    style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _showLifestyleInfo = false),
                  icon: Icon(Icons.close, color: textColor),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // immagine esplicativa
            SizedBox(
              height: 140,
              child: Image.asset(imagePath, fit: BoxFit.contain),
            ),
            const SizedBox(height: 10),

            // descrizione
            Text(
              description.trim(),
              style: TextStyle(color: textColor, fontSize: 13, height: 1.4),
              textAlign: TextAlign.left,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingTile({required String title, required Widget trailing}) {
    final textColor = Theme.of(context).textTheme.bodyMedium?.color ?? Colors.white;
    return ListTile(
      title: Text(title,
          style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.w500)),
      trailing: trailing,
    );
  }

  Widget _divider() => Divider(color: Colors.grey.withOpacity(0.4), height: 1, thickness: 0.8);

  DropdownButton<T> styledDropdown<T>({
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
      // Limita l’altezza massima del menu con le scelte (circa 5 elementi)
      menuMaxHeight: 260,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}
