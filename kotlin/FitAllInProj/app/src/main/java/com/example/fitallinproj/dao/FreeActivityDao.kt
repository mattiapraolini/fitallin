package com.example.fitallinproj.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.Query
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.entity.FreeActivityLog
import java.time.LocalDate

@Dao
interface FreeActivityDao {
    @Insert
    suspend fun insert(log: FreeActivityLog): Long

    @Query("""
        SELECT e.* FROM free_activity_log f
        JOIN exercises e ON e.id = f.exerciseId
        WHERE f.date = :date
        ORDER BY f.id
    """)
    suspend fun getFreeActivityForDate(date: LocalDate): List<Exercise>

    @Query("DELETE FROM free_activity_log WHERE id = :id")
    suspend fun delete(id: Long)
}