package com.example.fitallinproj.repository

import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.Record
import com.example.fitallinproj.entity.RecordType

class RecordRepository(private val db: AppDatabase) {

    suspend fun insertRecord(record: Record) = db.recordDao().insertRecord(record)
    suspend fun deleteRecord(record: Record) = db.recordDao().deleteRecord(record)
    suspend fun updateRecord(record: Record) = db.recordDao().updateRecord(record)

    fun getAllRecords() = db.recordDao().getAllRecords()
    fun searchRecord(query: String) = db.recordDao().searchRecord(query)

    // Nuovo metodo aggiunto
    fun getRecordsByType(type: RecordType) = db.recordDao().getRecordsByType(type)

    //metodo per record biometrico più recente
    suspend fun getLatestBiometric(): Record? = db.recordDao().getLatestBiometric()
}
