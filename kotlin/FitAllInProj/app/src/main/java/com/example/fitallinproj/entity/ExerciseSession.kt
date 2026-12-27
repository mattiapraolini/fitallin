package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.time.LocalDate

@Entity(tableName = "exercise_session")
data class ExerciseSession(
    @PrimaryKey(autoGenerate = true)
    val id: Long = 0,
    val exerciseId: Int,
    val routineId: Int?,
    val date: LocalDate,
    val totalSets: Int,
    val totalReps: Int,
    val dayIndex: Int?,
    val recoverySec: Int,
    val startedAt: Long = System.currentTimeMillis(),
    val finishedAt: Long? = null,
    val totalWorkMs: Long = 0L,
    val totalRecoveryMs: Long = 0L,
    val completed: Boolean = false,
    val steps: Int = 0,
    val distanceKm: Float = 0f

)