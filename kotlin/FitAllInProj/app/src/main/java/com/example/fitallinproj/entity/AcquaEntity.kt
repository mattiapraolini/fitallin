package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "acqua_table")
data class AcquaEntity(
    @PrimaryKey val data: String,
    val quantita: Double // ml di acqua bevuta

)
