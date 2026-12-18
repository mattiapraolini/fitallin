package com.example.fitallinproj.viewmodel

import android.app.Application
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import com.example.fitallinproj.repository.RecordRepository

class RecordViewModelFactory(
    private val app: Application,
    private val recordRepository: RecordRepository
) : ViewModelProvider.Factory {

    override fun <T : ViewModel> create(modelClass: Class<T>): T {
        if (modelClass.isAssignableFrom(RecordViewModel::class.java)) {
            return RecordViewModel(app, recordRepository) as T
        }
        throw IllegalArgumentException("Unknown ViewModel class")
    }
}
