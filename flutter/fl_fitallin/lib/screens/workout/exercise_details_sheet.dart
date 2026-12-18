import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/exercise.dart';
import '../../services/exercise_repository.dart';
import '../../services/exercise_session_repository.dart';
import '../../widgets/workout/chrono.dart';
import '../../widgets/workout/locked_banner.dart';
import 'add_exercise_screen.dart';
import '../../models/exercise_session.dart';




class ExerciseDetailsSheet extends StatelessWidget {
  const ExerciseDetailsSheet({
    super.key,
    required this.exercise,
    required this.repo,
    required this.sessionRepo,
    this.sessionConfig,
    this.onSessionSaved,
    this.showEditActions = true,
  });

  final Exercise exercise;
  final ExerciseRepository repo;
  final ExerciseSessionRepository? sessionRepo;
  final ExerciseSessionConfig? sessionConfig;
  final ValueChanged<ExerciseSessionResult>? onSessionSaved;
  final bool showEditActions;


  bool get _isCalendarFlow => sessionConfig != null;

  @override
  Widget build(BuildContext context) {

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      builder: (context, controller) {
        return SafeArea(
            top: false,
            bottom: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: ListView(
                  controller: controller,
                  children: [
                    // ---------- Header: titolo + azioni ----------
                    Stack(
                        alignment: Alignment.center,
                        children: [
                          Align(
                            alignment: Alignment.center,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 48),
                              child: Text(
                                exercise.name,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).textTheme.titleMedium?.color,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),

                          // Azioni visibili solo per esercizi creati dall'utente
                          if (exercise.isCustom && showEditActions)
                            Positioned(
                              right: 0,
                              child: Row(
                                children: [
                                  IconButton(
                                    tooltip: 'Modifica',
                                    icon: const Icon(Icons.edit),
                                    color: Colors.white,
                                    iconSize: 20,
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () async {
                                      final updated = await Navigator.push<bool>(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => AddExerciseScreen(
                                            title: 'Modifica esercizio',
                                            initial: exercise,
                                            onSave: (ex) async {
                                              // Mantiene id e flag custom
                                              final toUpdate = ex.copyWith(
                                                id: exercise.id,
                                                isCustom: true,
                                              );
                                              await repo.updateExercise(toUpdate);
                                            },
                                          ),
                                        ),
                                      );
                                      if (updated == true && context.mounted) {
                                        Navigator.pop(context, true); // chiude sheet -> ricarica lista
                                      }
                                    },
                                  ),
                                  IconButton(
                                    tooltip: 'Elimina',
                                    icon: const Icon(Icons.delete),
                                    iconSize: 20,
                                    color: Colors.white,
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () async {
                                      final ok = await showDialog<bool>(
                                        context: context,
                                        builder: (_) => AlertDialog(
                                          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                                          title: const Text('Eliminare esercizio?'),
                                          content: const Text(
                                            'L’esercizio verrà rimosso definitivamente dal manuale.',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(context, false),
                                              child: const Text(
                                                'Annulla',
                                                style: TextStyle(color: Colors.redAccent),
                                              ),
                                            ),
                                            FilledButton(
                                              onPressed: () => Navigator.pop(context, true),
                                              child: const Text('Elimina'),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (ok == true) {
                                        if (exercise.id != null) {
                                          await repo.deleteExercise(exercise.id!);
                                        }
                                        if (context.mounted) Navigator.pop(context, true);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            )
                        ]
                    ),

                    const SizedBox(height: 8),

                    // ---------- Media (gif/immagine) ----------
                    if ((exercise.gifUri ?? '').isNotEmpty ||
                        (exercise.imageUri ?? '').isNotEmpty)
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: 420,
                              maxHeight: 220,
                            ),
                            child: _mediaWidget(exercise),
                          ),
                        ),
                      ),

                    const SizedBox(height: 16),

                    // ---------- Gruppo muscolare ----------
                    Row(
                      children: [
                        Text(
                          'Gruppo muscolare:',
                          style:Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2A2925),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Theme.of(context).primaryColor, width: 1),
                          ),
                          child: Text(
                            exercise.muscleGroup,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // ---------- Descrizione ----------
                    Text(
                      exercise.description,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),

                    // ---------- Rest time (opzionale) ----------
                    if (exercise.recovery != null) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.timer, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Recupero: ${exercise.recovery} s',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                    if (_isCalendarFlow) ...[
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 8),

                      FutureBuilder<bool>(
                          future: sessionRepo!.isExerciseCompletedOnDay(
                            exerciseId: exercise.id!,
                            day: sessionConfig!.date,
                            expectedSets: sessionConfig!.sets ?? 0,
                          ),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: CircularProgressIndicator(),
                              );
                            }
                            final completed = snapshot.data!;
                            final isExtra = (sessionConfig!.isExtra == true) || ((sessionConfig!.sets ?? 0) == 0);
                            final d = sessionConfig!.date;
                            final today = DateTime.now();
                            final isSameDay = d.year == today.year && d.month == today.month && d.day == today.day;
                            if(isExtra && !isSameDay) {
                              return LockedBanner(
                                  text: 'Esercizio completato'
                              );
                            }
                            if(!isExtra && completed) {
                              return LockedBanner(
                                  text: 'Esercizio completato'
                              );
                            }
                            return ChronoPanel(
                              exercise: exercise,
                              sessionConfig: sessionConfig!,
                              onSessionSaved: onSessionSaved,
                              sessionRepo: sessionRepo!,
                            );
                          }
                      ),
                    ],
                  ],
                )
            )
        );
      },
    );
  }


  Widget _mediaWidget(Exercise e) {
    // Preferisci gif se presente, altrimenti immagine
    final path = (e.gifUri?.isNotEmpty ?? false) ? e.gifUri! : (e.imageUri ?? '');
    if (path.isEmpty) return const SizedBox.shrink();

    return path.startsWith('assets/')
        ? Image.asset(path, fit: BoxFit.cover)
        : Image.file(File(path), fit: BoxFit.cover);
  }
}












