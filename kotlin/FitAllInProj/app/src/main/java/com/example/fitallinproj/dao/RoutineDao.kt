package com.example.fitallinproj.dao

import androidx.room.Dao
import androidx.room.Delete
import androidx.room.Insert
import androidx.room.Query
import androidx.room.Transaction
import androidx.room.Update
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.entity.Routine
import com.example.fitallinproj.entity.RoutineExerciseCrossRef
import com.example.fitallinproj.entity.RoutineWithExercises
import com.example.fitallinproj.model.RoutineWithXrefs

@Dao
interface RoutineDao {

    @Insert
    suspend fun insertRoutine(routine: Routine): Long

    @Query("SELECT * FROM routines ORDER BY name")
    suspend fun getAllRoutines(): List<Routine>

    @Query("SELECT * FROM routines WHERE id = :id")
    suspend fun getRoutineById(id: Int): Routine?

    @Update
    suspend fun updateRoutine(routine: Routine)

    @Delete
    suspend fun deleteRoutine(routine: Routine)

    @Insert
    suspend fun insertRoutineExercise(xref: RoutineExerciseCrossRef)

    @Insert
    suspend fun insertRoutineExercises(xrefs: List<RoutineExerciseCrossRef>)

    @Delete
    suspend fun deleteRoutineExercise(xref: RoutineExerciseCrossRef)

    @Query("DELETE FROM routine_exercise_xref WHERE routineId = :routineId")
    suspend fun deleteXrefsForRoutine(routineId: Int)



    @Transaction
    @Query(
        """
        SELECT *
          FROM routines
          WHERE id = :routineId LIMIT 1
          """
    )
    suspend fun getRoutineWithExercises(routineId: Int): RoutineWithExercises?

    @Query("""
  DELETE FROM routine_exercise_xref 
  WHERE routineId = :routineId AND exerciseId = :exerciseId
""")
    suspend fun deleteXref(routineId: Int, exerciseId: Int)

    @Query("""SELECT * FROM routine_exercise_xref WHERE routineId = :routineId ORDER BY `order` ASC""")
    suspend fun getXrefsForRoutine(routineId: Int): List<RoutineExerciseCrossRef>

    @Query("""
  SELECT * 
  FROM routine_exercise_xref
  WHERE routineId = :rid
  ORDER BY dayIndex, [order], id
""")
    suspend fun getXrefsForRoutineOrdered(rid: Int): List<RoutineExerciseCrossRef>


    @Query("SELECT * FROM exercises WHERE id IN (:ids)")
    suspend fun getExercisesByIds(ids: List<Int>): List<Exercise>

    @Transaction
    @Query("SELECT * FROM routines ORDER BY name")
    suspend fun getAllRoutinesWithExercises(): List<RoutineWithExercises>

    @Transaction
    @Query("SELECT * FROM routines WHERE isPredefined = 1")
    suspend fun getPredefinedRoutines(): List<RoutineWithExercises>

    @Transaction
    @Query("SELECT * FROM routines WHERE isPredefined = 0")
    suspend fun getUserRoutines(): List<RoutineWithExercises>

    @Transaction
    @Query("SELECT * FROM routines WHERE id = :routineId LIMIT 1")
    suspend fun getRoutineWithXrefs(routineId: Int): RoutineWithXrefs?

    @Query("""
    SELECT DISTINCT e.muscleGroup AS groupName
    FROM routine_exercise_xref AS rec
    JOIN exercises AS e ON e.id = rec.exerciseId
    WHERE rec.routineId = :routineId
    AND rec.dayIndex  = :dayIndex
    ORDER BY groupName COLLATE NOCASE
""")
    suspend fun distinctGroupsForDay(
        routineId: Int,
        dayIndex: Int
    ): List<String>

    @Query("""
    SELECT CASE 
             WHEN COUNT(*) = 0 THEN 0 
             ELSE MAX(dayIndex) + 1 
           END
    FROM routine_exercise_xref
    WHERE routineId = :rid
""")
    suspend fun getRoutineDaysCount(rid: Int): Int


    // Per i test
    @Query("SELECT * FROM routine_exercise_xref")
    suspend fun getAllCrossRefsForTest(): List<RoutineExerciseCrossRef>


}