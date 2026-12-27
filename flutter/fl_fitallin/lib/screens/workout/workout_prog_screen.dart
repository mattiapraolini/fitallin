import 'package:fl_fitallin/screens/workout/workout_routine_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:fl_fitallin/models/workout_routine.dart';
import 'package:fl_fitallin/services/repository/workout_repository.dart';

import '../../models/exercise.dart';
import '../../models/routine_day.dart';
import 'add_routine_screen.dart';


class WorkoutProgScreen extends StatefulWidget {
  const WorkoutProgScreen({super.key});

  @override
  State<WorkoutProgScreen> createState() => _WorkoutProgScreenState();
}

class _WorkoutProgScreenState extends State<WorkoutProgScreen> {
  final WorkoutRepository _repo = WorkoutRepository();
  final _search = TextEditingController();

  bool _loading = true;
  String _selectedCategory = 'Filtra per...'; // Categorie possibili: Nome(ordine alfabetico), Schede aggiunte da te
  List<WorkoutRoutine> _routines = [];
  final Map<int, Exercise> _exerciseCache = {};

  @override
  void initState() {
    super.initState();
    _loadRoutines();
  }

  Future<void> _loadRoutines() async {
    setState(() => _loading = true);
    _routines = await _repo.getAll();
    setState(() => _loading = false);
  }

  List<WorkoutRoutine> get _filtered {
    final q = _search.text.trim().toLowerCase();
    var list = q.isEmpty ?
    List<WorkoutRoutine>.from(_routines) : _routines.where((r) =>
        r.name.toLowerCase().contains(q)).toList();
    if (_selectedCategory == 'Create da te') {
      list = list.where((r) => r.isCustom).toList();
    }

    switch (_selectedCategory) {
      case 'Nome':
        list.sort((a, b) =>
            a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case 'Create da te':
        list = list.where((r) => r.isCustom).toList();
        list.sort((a, b) =>
            a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
    }
    return list;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme
          .of(context)
          .scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Schede Di Allenamento'),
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
                        style: Theme.of(context).textTheme.bodyMedium,
                        decoration: InputDecoration(
                            hintText: 'Cerca scheda...',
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
                              value:'Create da te',
                              child: Text(
                                'Create da te',
                                style: baseStyle(_selectedCategory == 'Create da te'),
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
                  child: CircularProgressIndicator()) :
              ListView.separated(
                itemCount: _filtered.length,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final r = _filtered[i];
                  return _RoutineTile(routine: r, onTap: () async {
                    await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                WorkoutRoutineDetailScreen(
                                  routineId: r.id!,
                                )
                        )
                    );
                    if (!mounted) return;
                    await _loadRoutines();
                    setState(() {});
                  }
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Theme.of(context).primaryColor,
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => AddRoutineScreen(
              title: 'Nuova Scheda',
              exerciseCache: _exerciseCache,
              onSaveFinal: (WorkoutRoutine r, List<RoutineDay> days) async {
                await _repo.insertRoutine(workoutRoutine: r, days: days);
              },
            ),
            ),
          );
          if(created == true && mounted) {
            await _loadRoutines();
          }
        },
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }
}

class _RoutineTile extends StatelessWidget {
  const _RoutineTile({
    required this.routine,
    required this.onTap,
  });

  final WorkoutRoutine routine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme
                .of(context)
                .cardColor
                .withOpacity(.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme
                  .of(context)
                  .dividerColor
                  .withOpacity(.02),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Theme
                    .of(context)
                    .primaryColor,
                child: const Icon(Icons.fitness_center_rounded),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  routine.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if(routine.isFavourite)...[
                const SizedBox(width: 8),
                const Icon(Icons.favorite, color: Colors.yellow),
              ],
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

