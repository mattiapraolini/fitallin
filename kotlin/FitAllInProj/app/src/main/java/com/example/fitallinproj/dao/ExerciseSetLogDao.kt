package com.example.fitallinproj.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.Query
import com.example.fitallinproj.entity.ExerciseSetLog

@Dao
interface ExerciseSetLogDao {
    @Insert
    suspend fun insert(log: ExerciseSetLog): Long

    @Query("SELECT COUNT(*) FROM exercise_set_log WHERE sessionId = :sessionId")
    suspend fun countSetsForSession(sessionId: Long): Int

    @Query("UPDATE exercise_set_log SET recoveryMs = :recoveryMs WHERE id = :id")
    suspend fun updateRecoveryMs(id: Long, recoveryMs: Long)
}