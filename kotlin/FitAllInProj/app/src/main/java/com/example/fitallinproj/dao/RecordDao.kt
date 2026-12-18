package com.example.fitallinproj.dao

import androidx.lifecycle.LiveData
import androidx.room.Dao
import androidx.room.Insert
import androidx.room.Query
import androidx.room.Update
import androidx.room.Delete
import com.example.fitallinproj.entity.Record
import com.example.fitallinproj.entity.RecordType

@Dao
interface RecordDao {

    @Insert
    suspend fun insertRecord(record: Record)

    @Update
    suspend fun updateRecord(record: Record)

    @Delete
    suspend fun deleteRecord(record: Record)

    // Tutti i record ordinati per data decrescente
    @Query("SELECT * FROM record ORDER BY date DESC")
    fun getAllRecords(): LiveData<List<Record>>

    // Record filtrati per tipo e ordinati per data decrescente
    @Query("SELECT * FROM record WHERE type = :type ORDER BY date DESC")
    fun getRecordsByType(type: RecordType): LiveData<List<Record>>

    // Ricerca per esercizio nei record prestazionali, ordinata per data decrescente
    @Query("SELECT * FROM record WHERE exercise LIKE '%' || :query || '%' ORDER BY date DESC")
    fun searchRecord(query: String): LiveData<List<Record>>


    // Necessario al GoalViewModel | Dà sia l’accesso sincrono/suspend (per il salvataggio) sia la LiveData per osservare i cambiamenti
    @Query("SELECT * FROM record WHERE type = :type ORDER BY date DESC LIMIT 1")
    suspend fun getLatestOfType(type: RecordType): Record?

    suspend fun getLatestBiometric(): Record? = getLatestOfType(RecordType.BIOMETRIC)

    // LIVE version
    @Query("SELECT * FROM record WHERE type = :type ORDER BY date DESC LIMIT 1")
    fun getLatestOfTypeLive(type: RecordType): LiveData<Record?>

    fun getLatestBiometricLive(): LiveData<Record?> = getLatestOfTypeLive(RecordType.BIOMETRIC)
}
