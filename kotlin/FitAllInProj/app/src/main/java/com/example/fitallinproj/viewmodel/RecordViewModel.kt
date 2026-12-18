package com.example.fitallinproj.viewmodel

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.example.fitallinproj.entity.Record
import com.example.fitallinproj.repository.RecordRepository
import kotlinx.coroutines.launch

class RecordViewModel(
    app: Application,
    private val recordRepository: RecordRepository
) : AndroidViewModel(app) {

    val allRecords = recordRepository.getAllRecords()

    // Stato UI per rimanere nella tab selezionata
    var currentRecordType: String = "biometric"

    fun addRecord(record: Record) = viewModelScope.launch {
        recordRepository.insertRecord(record)
    }

    fun deleteRecord(record: Record) = viewModelScope.launch {
        recordRepository.deleteRecord(record)
    }

    fun updateRecord(record: Record) = viewModelScope.launch {
        recordRepository.updateRecord(record)
    }
}
