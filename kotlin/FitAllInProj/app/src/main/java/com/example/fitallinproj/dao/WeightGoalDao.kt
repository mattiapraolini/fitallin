package com.example.fitallinproj.dao

import androidx.lifecycle.LiveData
import androidx.room.*
import com.example.fitallinproj.entity.WeightGoal

@Dao
interface WeightGoalDao {
    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insert(goal: WeightGoal): Long

    @Update
    suspend fun update(goal: WeightGoal)

    @Query("SELECT * FROM weight_goals WHERE isActive = 1 LIMIT 1")
    fun getActiveGoal(): LiveData<WeightGoal?>

    @Query("UPDATE weight_goals SET isActive = 0 WHERE id != :keepId")
    suspend fun deactivateOthers(keepId: Long)

    @Query("UPDATE weight_goals SET isActive = 0 WHERE id = :id")
    suspend fun deactivateGoal(id: Long)

    @Query("SELECT * FROM weight_goals WHERE isActive = 1 LIMIT 1")
    suspend fun getActiveGoalNow(): WeightGoal?
}
