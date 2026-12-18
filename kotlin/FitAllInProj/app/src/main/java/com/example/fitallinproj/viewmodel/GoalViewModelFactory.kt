package com.example.fitallinproj.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import com.example.fitallinproj.repository.GoalRepository

class GoalViewModelFactory(private val repo: GoalRepository) : ViewModelProvider.Factory {
    override fun <T : ViewModel> create(modelClass: Class<T>): T {
        if (modelClass.isAssignableFrom(GoalViewModel::class.java)) {
            return GoalViewModel(repo) as T
        }
        throw IllegalArgumentException("Unknown ViewModel class")
    }
}
