package com.example.fitallinproj.entity

import androidx.room.Entity
import java.time.LocalDate

@Entity(tableName = "workout_plan", primaryKeys = ["date"])
data class WorkoutPlan(
    val date: LocalDate,
    val dayIndex: Int,     // es: Giorno 0 = Lunedì, Giorno 1 = Mercoledì, ecc.
    val routineId: Int,
    val groups: String?
) {
    companion object {
        const val SKIP = -1
    }
}