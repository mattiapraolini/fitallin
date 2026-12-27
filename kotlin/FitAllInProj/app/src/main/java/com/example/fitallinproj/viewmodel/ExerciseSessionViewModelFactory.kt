package com.example.fitallinproj.viewmodel

import android.content.Context
import android.os.Build
import androidx.annotation.RequiresApi
import androidx.lifecycle.AbstractSavedStateViewModelFactory
import androidx.lifecycle.SavedStateHandle
import androidx.lifecycle.ViewModel
import androidx.savedstate.SavedStateRegistryOwner
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.repository.ExerciseSessionRepository
import com.example.fitallinproj.repository.RecordRepository

class ExerciseSessionViewModelFactory(

    owner: SavedStateRegistryOwner,
    private val appContext: Context,
    private val args: ExerciseSessionViewModel.VMArgs
): AbstractSavedStateViewModelFactory(owner, null) {

    @RequiresApi(Build.VERSION_CODES.O)
    @Suppress("UNCHECKED_CAST")
    override fun <T : ViewModel> create(
        key: String,
        modelClass: Class<T>,
        handle: SavedStateHandle
    ): T {
        val db = AppDatabase.getInstance(appContext.applicationContext)
        val prefs = appContext.applicationContext
            .getSharedPreferences("exercise_timer_state", Context.MODE_PRIVATE)
        val repo = ExerciseSessionRepository(db, prefs)
        val recordRepo = RecordRepository(db)

        return ExerciseSessionViewModel(repo = repo, recordRepo = recordRepo, savedState = handle, args = args) as T

    }
}
