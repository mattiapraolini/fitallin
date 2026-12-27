package com.example.fitallinproj.dao

import androidx.room.Dao
import androidx.room.Delete
import androidx.room.Insert
import androidx.room.Query
import androidx.room.Update
import com.example.fitallinproj.entity.Exercise

@Dao
interface ExerciseDao {
    @Query("SELECT * FROM exercises ORDER BY name")
    suspend fun getAllExercises(): List<Exercise>

    @Query("SELECT * FROM exercises WHERE id = :id")
    suspend fun getExerciseById(id: Int): Exercise?

    @Query("SELECT COUNT (*) FROM exercises")
    suspend fun countExercises(): Int

    @Query("SELECT * FROM exercises WHERE id IN (:ids)")
    suspend fun getExercisesByIds(ids: List<Int>): List<Exercise>

    @Insert
    suspend fun insertExercise (exercise: Exercise) : Long

    @Insert
    suspend fun insertAllExercises(exercises: List<Exercise>) : List<Long>

    @Update
    suspend fun update (exercise: Exercise)

    @Delete
    suspend fun delete (exercise: Exercise)

    @Query("SELECT * FROM exercises WHERE muscleGroup = :group ORDER BY name")
    suspend fun getExercisesByMuscleGroup(group: String): List<Exercise>

    @Query("""
        SELECT *
          FROM exercises
          WHERE name LIKE REPLACE(:pattern, '*', '%')
          ORDER BY name
    """)
    suspend fun getExercisesByNamePattern(pattern: String): List<Exercise>

}