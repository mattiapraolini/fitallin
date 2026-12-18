import 'package:fl_fitallin/services/exercise_repository.dart';
import 'package:flutter/material.dart';
import '../../models/exercise.dart';
import '../../widgets/workout/exercise_tile.dart';
import '../../widgets/workout/group_header.dart';
import 'add_exercise_screen.dart';
import 'exercise_details_sheet.dart';

class ExHandbookScreen extends StatefulWidget {
  const ExHandbookScreen({super.key});


  @override
  State<ExHandbookScreen> createState() => _ExHandbookScreenState();
}

class _ExHandbookScreenState extends State<ExHandbookScreen> {

  List<Exercise> _exercises = [];
  bool _loading = true;
  String _selectedCategory = 'Filtra per...'; // Categorie possibili: Nome(ordine alfabetico), Gruppo Muscolare, Esercizi Aggiunti Da Te
  final TextEditingController _search = TextEditingController();
  final repo = ExerciseRepository();


  @override
  void initState(){
    super.initState();
    _loadExercises();
  }

  @override
  void dispose(){
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadExercises() async{
    setState(() =>  _loading = true);
    _exercises = await repo.getAll();
    setState(() => _loading = false);
  }

  List<Exercise> get _filtered {
    final q = _search.text.trim().toLowerCase();
    var list = q.isEmpty?
    List<Exercise>.from(_exercises): _exercises.where((e) =>
        e.name.toLowerCase().contains(q)).toList();

    switch(_selectedCategory){
      case 'Nome':
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;

      case "Gruppo Muscolare":
        list.sort((a, b) => a.muscleGroup.toLowerCase().compareTo(b.muscleGroup.toLowerCase()));
        break;

      case "Esercizi Aggiunti Da Te":
        list = list.where((e) => e.isCustom).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
    }
    return list;
  }

  Future<void> _openExDetailsSheet(Exercise exercise) async {
    final changed = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (_)  => ExerciseDetailsSheet(
          exercise: exercise,
          repo: repo,
          sessionRepo: null,
          showEditActions: true,
        )
    ) ;

    if(changed == true) {
      await _loadExercises();
      if(!mounted) return;
      setState(() {});
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme
          .of(context)
          .scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Manuale Degli Esercizi'),
        backgroundColor: Theme
            .of(context)
            .appBarTheme
            .backgroundColor,
        foregroundColor: Theme
            .of(context)
            .appBarTheme
            .foregroundColor,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        style: Theme
                            .of(context)
                            .textTheme
                            .bodyMedium,
                        decoration: InputDecoration(
                            hintText: 'Cerca esercizio...',
                            prefixIcon: Icon(Icons.search,)
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      const popupBg = Color(0xFF2A2925);
                      const textColor = Color(0xFFF5F1D0);
                      const selectedColor = Color(0xFFFFF313);

                      TextStyle baseStyle(bool isSelected) => TextStyle(
                        color: isSelected ? selectedColor : textColor,
                        fontWeight: isSelected ? FontWeight.w700: FontWeight.w400,
                        fontSize: 16,
                      );

                      final selected = await showMenu<String>(
                        context: context,
                        position: RelativeRect.fromLTRB(100, 120, 16, 0),
                        color: popupBg,
                        items: [
                          PopupMenuItem(
                              value: 'Nome',
                              child: Text(
                                'Nome',
                                style: baseStyle(_selectedCategory == 'Nome'),
                              )
                          ),
                          PopupMenuItem(
                              value: 'Gruppo Muscolare',
                              child: Text(
                                'Gruppo Muscolare',
                                style: baseStyle(_selectedCategory == 'Gruppo Muscolare'),
                              )
                          ),
                          PopupMenuItem(
                              value: 'Esercizi Aggiunti Da Te',
                              child: Text(
                                'Esercizi Aggiunti Da Te',
                                style: baseStyle(_selectedCategory == 'Esercizi Aggiunti Da Te'),
                              )
                          ),
                        ],
                      );
                      if (selected != null) {
                        setState(() {
                          _selectedCategory = selected;
                        });
                      }
                    },
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Theme
                            .of(context)
                            .primaryColor,

                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Theme
                                .of(context)
                                .primaryColor
                                .withOpacity(0.6)),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        children: [
                          Text(_selectedCategory,
                            style: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(Icons.expand_more, color: Colors.black),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading ?
              const Center(
                  child: CircularProgressIndicator()) : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  if(_selectedCategory == 'Gruppo Muscolare') ... [
                    for (final group in _filtered.map((e) => e.muscleGroup)
                        .toSet()
                        .toList()
                      ..sort())
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GroupHeader(title: group.toUpperCase()),
                          ..._filtered.where((e) => e.muscleGroup == group)
                              .map((e) =>
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: ExerciseTile(exercise: e, onTap: () => _openExDetailsSheet(e)),
                              )
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                  ] else ...[
                    for (final e in _filtered)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: ExerciseTile(exercise: e, onTap: () => _openExDetailsSheet(e)),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final created = await
          Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (context) => AddExerciseScreen(
                title: 'Aggiungi nuovo esercizio',
                onSave: (exercise) async{
                  await repo.addExercise(exercise.copyWith(isCustom: true));
                },
              ),
            ),
          );
          if (created == true) {
            await _loadExercises();
            if (!mounted) return;
            setState(() {});
          }
        },
        tooltip: 'Aggiungi nuovo esercizio',
        backgroundColor: Theme.of(context).primaryColor,
        child: const Icon(Icons.add),
      ),
    );
  }
}
