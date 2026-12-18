package com.example.fitallinproj.viewmodel

import com.example.fitallinproj.entity.WeightGoal
import com.example.fitallinproj.repository.GoalRepository
import androidx.lifecycle.LiveData
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.launch


class GoalViewModel(private val repo: GoalRepository) : ViewModel() {

    val activeGoal: LiveData<WeightGoal?> = repo.getActiveGoal()

    fun saveWeightGoal(target: Float, targetMillis: Long?, initialWeight: Float? = null) {
        viewModelScope.launch {
            val goal = WeightGoal(
                targetWeight = target,
                initialWeight = initialWeight,
                startTimestamp = if (initialWeight != null) System.currentTimeMillis() else null,
                targetTimestamp = targetMillis,
                isActive = true
            )
            repo.saveGoal(goal)
        }
    }

    fun updateInitialWeightForActive(initialWeight: Float) {
        viewModelScope.launch {
            val current = repo.getActiveGoalNow() ?: return@launch
            val updated = current.copy(
                initialWeight = initialWeight,
                startTimestamp = System.currentTimeMillis()
            )
            repo.updateGoal(updated)
        }
    }
}
