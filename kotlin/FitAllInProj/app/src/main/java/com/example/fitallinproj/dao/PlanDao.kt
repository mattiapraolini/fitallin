package com.example.fitallinproj.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import com.example.fitallinproj.entity.WorkoutPlan
import java.time.LocalDate

@Dao
interface PlanDao {
    @Query("SELECT * FROM workout_plan WHERE date BETWEEN :first AND :last ORDER BY date")
    suspend fun getPlansBetween(first: LocalDate, last: LocalDate): List<WorkoutPlan>

    @Query("SELECT * FROM workout_plan WHERE date = :date")
    suspend fun planByDate(date: LocalDate): WorkoutPlan?

    @Insert(onConflict = OnConflictStrategy.Companion.REPLACE)
    suspend fun upsert(plan: WorkoutPlan)

    @Query("DELETE FROM workout_plan WHERE date = :date")
    suspend fun delete(date: LocalDate)

    @Query("""
    SELECT * FROM workout_plan
    WHERE date BETWEEN :start AND :end
    AND ('groups' IS NULL OR 'groups' <> '')
""")
    suspend fun manualPlansInRange(
        start: LocalDate,
        end: LocalDate
    ): List<WorkoutPlan>


    @Query("""
SELECT COUNT(*)
FROM routine_exercise_xref rdx
JOIN exercises e ON e.id = rdx.exerciseId
WHERE rdx.routineId = :routineId
  AND rdx.dayIndex  = :dayIndex
  AND e.muscleGroup IN (:allowedGroups)
  AND e.muscleGroup <> :extraGroup
""")
    suspend fun plannedExerciseCount(
        routineId: Int,
        dayIndex: Int,
        allowedGroups: List<String>,
        extraGroup: String = "Extra"
    ): Int
}