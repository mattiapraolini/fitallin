package com.example.fitallinproj.dao

import androidx.room.*
import com.example.fitallinproj.entity.AcquaEntity


@Dao
interface AcquaDao {

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insert(acqua: AcquaEntity)

    @Query("SELECT quantita FROM acqua_table WHERE data = :data LIMIT 1")
    suspend fun getAcquaByData(data: String): Double?

}
