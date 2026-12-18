package com.example.fitallinproj.repository

import com.example.fitallinproj.entity.WeightGoal
import androidx.lifecycle.LiveData
import com.example.fitallinproj.dao.WeightGoalDao

class GoalRepository(private val dao: WeightGoalDao) {
    fun getActiveGoal(): LiveData<WeightGoal?> = dao.getActiveGoal()

    suspend fun saveGoal(goal: WeightGoal): Long {
        val id = dao.insert(goal)
        dao.deactivateOthers(id)
        return id
    }

    suspend fun updateGoal(goal: WeightGoal) = dao.update(goal)

    suspend fun getActiveGoalNow(): WeightGoal? = dao.getActiveGoalNow()
}

