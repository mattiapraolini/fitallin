import 'package:fl_fitallin/models/full_workout_routine.dart';
import 'package:flutter/material.dart';
import 'add_routine_days_screen.dart';
import 'package:fl_fitallin/models/exercise.dart';
import 'package:fl_fitallin/models/workout_routine.dart';
import 'package:fl_fitallin/models/routine_day.dart';



class AddRoutineScreen extends StatefulWidget {
  const AddRoutineScreen({
    super.key,
    this.title = 'Nuova Scheda',
    this.initialFull,
    this.exerciseCache = const {},
    required this.onSaveFinal,
  });

    final String title;
    final FullWorkoutRoutine? initialFull;
    final Map<int, Exercise> exerciseCache;
    final Future<void> Function(WorkoutRoutine routine, List<RoutineDay> days) onSaveFinal;


  @override
  State<AddRoutineScreen> createState() => _AddRoutineScreenState();
}

class _AddRoutineScreenState extends State<AddRoutineScreen>{
  final _nameController = TextEditingController();
  final List<bool> _selectedDays = List.filled(7, false);
  final _daysShort = const ['L', 'M', 'M', 'G', 'V', 'S', 'D'];
  final _daysFull = const ['Lunedi', 'Martedi', 'Mercoledi', 'Giovedi', 'Venerdi', 'Sabato', 'Domenica'];
  final _formKey = GlobalKey<FormState>();

  @override
  void initState(){
    super.initState();
    final initial = widget.initialFull;
    if(initial != null){
      _nameController.text = initial.workoutRoutine.name;
      for (final d in initial.days){
        if(d.dayIndex >= 0 && d.dayIndex < 7){
          _selectedDays[d.dayIndex] = true;
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  List<int> get _selectedIndexes =>
      _selectedDays.asMap()
      .entries
      .where((e) => e.value)
      .map((e) => e.key)
      .toList(growable: false);

  void _submit(){
    if(! _formKey.currentState!.validate()) {
      return;
    }

    final name = _nameController.text.trim();
    final indexes = _selectedIndexes;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddRoutineDaysScreen(
          name: name,
          selectedIndexes: indexes,
          initialFull: widget.initialFull,
          exerciseCache: widget.exerciseCache,
          onSaveFinal: widget.onSaveFinal,
        ),
      ),
    ).then((res) {
      if(res == true){
        Navigator.pop(context, true);
      }
    });
  }

  @override
  Widget build(BuildContext context){
    return Scaffold(
    appBar: AppBar(
      title: Text(widget.title)
    ),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nome Scheda',
              hintText: 'Es. Full Body',
              border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: (v) => (v == null || v.trim().isEmpty)? 'Nome obbligatorio' : null,
          ),
          const SizedBox(height: 28),
          Text('Seleziona i giorni in cui ti vuoi allenare', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),

          FormField<List<int>>(
             initialValue: _selectedIndexes,
             validator: (value){
               final list = value ?? const <int>[];
               if(list.isEmpty){
                 return 'Seleziona almeno un giorno';
               }
               return null;
             },
            builder: (state) {
              return Column(
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(_daysShort.length, (i) {
                      final selected = _selectedDays[i];
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedDays[i] = !_selectedDays[i];
                          });
                          state.didChange(_selectedIndexes);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 80,
                          height: 70,
                          decoration: BoxDecoration(
                            color: selected
                                ? Theme.of(context).primaryColor
                                : Colors.white10,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? Theme.of(context).primaryColor.withOpacity(0.8)
                                  : Colors.grey.withOpacity(0.3),
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _daysShort[i],
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: selected ? Colors.black : Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _daysFull[i],
                                style: TextStyle(
                                  fontSize: 11,
                                  color: selected ? Colors.black87 : Colors.grey[400],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),

                  if (state.hasError) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        state.errorText!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height:32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                   foregroundColor: Colors.red,
                   textStyle: const TextStyle(fontWeight: FontWeight.w600),
                   ),
                child: const Text('ANNULLA'),
              ),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal:22, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                  ),
                child:const Text('Avanti', style: TextStyle(fontWeight: FontWeight.bold),
                  ),
              ),
            ],
          )
        ],
       ),
      ),
    )
   );
  }
}