package com.example.fitallinproj.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import com.example.fitallinproj.entity.WorkoutLog
import java.time.LocalDate

@Dao
interface WorkoutDao {
    @Query("SELECT * FROM workout_log WHERE date BETWEEN :start AND :end")
    suspend fun logsBetween(start: LocalDate, end: LocalDate): List<WorkoutLog>

    @Insert(onConflict = OnConflictStrategy.Companion.REPLACE)
    suspend fun insert(log: WorkoutLog)

    @Query("SELECT COUNT(*) FROM workout_log WHERE date = :date")
    suspend fun exists(date: LocalDate): Int

    @Query("DELETE FROM workout_log WHERE date = :date")
    suspend fun delete(date: LocalDate)

    @Query("SELECT * FROM workout_log WHERE date = :date LIMIT 1")
    suspend fun getByDate(date: LocalDate): WorkoutLog?

}