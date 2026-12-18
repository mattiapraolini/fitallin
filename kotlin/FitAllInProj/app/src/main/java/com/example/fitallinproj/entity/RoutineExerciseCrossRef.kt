package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey

@Entity(
    tableName = "routine_exercise_xref",
    indices = [Index("routineId"),
        Index("exerciseId")],

)
data class RoutineExerciseCrossRef(
    @PrimaryKey(autoGenerate = true)
    val id: Long = 0L,
    val routineId: Int,
    val exerciseId: Int,
    var order: Int,
    val sets: Int,
    val reps: Int,
    val dayIndex: Int
)