package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.time.LocalDate

@Entity(tableName = "workout_log")
data class WorkoutLog(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val date: LocalDate,
    val routineId: Int,       // quale scheda era “attiva” quel giorno
    val done: Boolean = true,
    val dayIndex: Int?,
    val completedAt: Long = System.currentTimeMillis()// per semplicità: se c’è è done=true
)