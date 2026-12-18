package com.example.fitallinproj.database

import android.content.Context
import android.util.Log
import com.example.fitallinproj.dao.ExerciseDao
import com.example.fitallinproj.dao.RoutineDao
import com.example.fitallinproj.entity.Routine
import com.example.fitallinproj.entity.RoutineExerciseCrossRef
import com.example.fitallinproj.repository.ExercisesSeedRepository
import com.example.fitallinproj.repository.RoutinesSeedRepository
import kotlin.collections.associateBy
import kotlin.collections.forEach
import kotlin.collections.isNotEmpty
import kotlin.collections.sortedBy

private fun String.norm(): String = trim().lowercase()

class SeedManager(
    private val appContext: Context,
    private val exerciseDao: ExerciseDao,
    private val routineDao: RoutineDao
) {

    suspend fun seedAll() {
        seedExercises()
        seedRoutines()
    }

    private suspend fun seedExercises() {
        val repo = ExercisesSeedRepository(appContext)
        val exercises = repo.loadFromAssets("exercises.json")
        if (exercises.isNotEmpty()) {
            val resultIds = exerciseDao.insertAllExercises(exercises)
            val insertedCount = resultIds.count {it != -1L}
            Log.d("Seed", "Inseriti ${insertedCount}  nuovi esercizi. Dal JSON: ${exercises.size}")
        } else {
            Log.w("Seed", "Nessun esercizio da inserire")
        }

    }

    private suspend fun seedRoutines() {
        val repo = RoutinesSeedRepository(appContext)
        val routines = repo.loadFromAssets("routines.json")
        if (routines.isEmpty()) {
            Log.w("Seed", "Nessuna routine nel JSON")
            return
        }

        val nameToId = exerciseDao.getAllExercises()
            .associateBy({ it.name.norm() }, { it.id })

        routines.forEach { r ->
            val routineId = routineDao.insertRoutine(
                Routine(
                    id = 0,
                    name = r.name,
                    description = r.description ?: "",
                    isPredefined = true
                )
            ).toInt()

            var orderCounter = 1
            r.days.sortedBy { it.dayIndex }.forEach { day ->
                day.exercises.forEach { ex ->
                    val exId = nameToId[ex.exerciseName.norm()]
                    if (exId == null) {
                        Log.w("Seed", "Esercizio NON TROVATO nella routine '${r.name}': '${ex.exerciseName}'")
                    } else {
                        routineDao.insertRoutineExercise(
                            RoutineExerciseCrossRef(
                                routineId = routineId,
                                exerciseId = exId,
                                order = orderCounter++,
                                sets = ex.sets,
                                reps = ex.reps,
                                dayIndex = day.dayIndex
                            )
                        )
                    }
                }
            }
            Log.d("Seed", "Routine inserita: ${r.name}")
        }
    }
}