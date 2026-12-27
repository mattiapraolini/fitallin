package com.example.fitallinproj.helpers

import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.ExerciseSession
import java.time.LocalDate
import kotlin.math.*

data class DailyMet(
    val totalMetMin: Double, // somma algebrica dei vari prodotti per il met (Met_i x minuti_i)
    val weightedMet: Double // met ricavato con la media ponderata
)

suspend fun computeDailyMet(
    db: AppDatabase,
    date: LocalDate
): DailyMet {
    val session: List<ExerciseSession> = db.exerciseSessionDao().getSessionByDate(date)
    var sumMinutes = 0.0
    var sumMetMinutes = 0.0
    for(s in session){
        val exerciseName = db.exerciseDao().getExerciseById(s.exerciseId)?.name?: ""
        val met = metForExercise(exerciseName)
        val minutes = max(0.0, s.totalWorkMs/60000.0)
        sumMinutes += minutes
        sumMetMinutes += met * minutes
    }
    val weighted = if (sumMinutes > 0) sumMetMinutes / sumMinutes else 0.0
    return DailyMet(sumMinutes, weighted)
}
