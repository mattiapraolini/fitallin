package com.example.fitallinproj.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.Query
import androidx.room.Update
import com.example.fitallinproj.entity.ExerciseSession
import com.example.fitallinproj.model.DailySummary
import java.time.LocalDate

@Dao
interface ExerciseSessionDao {
    @Insert
    suspend fun insert(session: ExerciseSession): Long

    @Update
    suspend fun update(session: ExerciseSession)

    @Query("""
        SELECT * FROM exercise_session WHERE date = :date 
        AND exerciseId = :exerciseId 
        AND (:routineId IS NULL OR routineId = :routineId)
        AND (:dayIndex is NULL OR dayIndex = :dayIndex) 
        ORDER BY id DESC LIMIT 1
    """)
    suspend fun getLastSession(
        date: LocalDate,
        exerciseId: Int,
        routineId: Int?,
        dayIndex: Int?
    ): ExerciseSession?

    @Query("SELECT * FROM exercise_session WHERE id = :id")
    suspend fun getSessionById(id: Long): ExerciseSession?

    @Query("""
        SELECT * FROM exercise_session WHERE date = :date AND completed = 1 ORDER BY finishedAt DESC
    """)
    suspend fun getCompletedSessions(date: LocalDate): List<ExerciseSession>

    @Query("""
        SELECT COUNT (DISTINCT exerciseId) AS nExercises, 
        COALESCE(SUM(totalWorkMs), 0) AS workMs, 
        COALESCE(SUM(totalRecoveryMs), 0) AS recoveryMs,
        COALESCE(SUM(distanceKm), 0) AS distanceKm
         from exercise_session WHERE date = :date and completed = 1
    """)
    suspend fun getDailySummary(date: LocalDate): DailySummary

    @Query("""
    UPDATE exercise_session
    SET totalWorkMs = totalWorkMs + :deltaWork,
        totalRecoveryMs = totalRecoveryMs + :deltaRecovery
    WHERE id = :sessionId
""")
    suspend fun addWorkAndRecovery(sessionId: Long, deltaWork: Long, deltaRecovery: Long)

    @Query("UPDATE exercise_session SET totalSets = :sets WHERE id = :sessionId")
    suspend fun updateTotalSets(sessionId: Long, sets: Int)

    @Query("UPDATE exercise_session SET totalReps = :reps WHERE id = :sessionId")
    suspend fun updateTotalReps(sessionId: Long, reps: Int)


    @Query("UPDATE exercise_session SET steps = :steps, distanceKm = :distanceKm WHERE id = :sessionId")
    suspend fun updateStepsAndDistance(sessionId: Long, steps: Int, distanceKm: Float)

    @Query("SELECT * FROM exercise_session WHERE date = :date")
    suspend fun getSessionByDate(date: LocalDate): List<ExerciseSession>

    @Query("""
SELECT COUNT(DISTINCT s.exerciseId)
FROM exercise_session s
JOIN exercises e ON e.id = s.exerciseId
WHERE s.date       = :date
  AND s.completed  = 1
  AND e.muscleGroup IN (:allowedGroups)
  AND e.muscleGroup <> :extraGroup
""")
    suspend fun completedExerciseCount(
        date: LocalDate,
        allowedGroups: List<String>,
        extraGroup: String = "Extra"
    ): Int

    @Query("""
        SELECT * 
        FROM exercise_session
        WHERE date = :date
        AND exerciseId = :exerciseId
        ORDER BY startedAt ASC
        """)
    suspend fun getSessionsForDate(date: LocalDate, exerciseId: Int): List<ExerciseSession>

    @Query("""
    SELECT DISTINCT e.muscleGroup
    FROM exercise_session s
    JOIN exercises e ON e.id = s.exerciseId
    WHERE s.date = :date
      AND s.completed = 1
      AND e.muscleGroup <> :extraGroup
""")
    suspend fun completedGroupsForDate(
        date: LocalDate,
        extraGroup: String = "Extra"
    ): List<String>

}