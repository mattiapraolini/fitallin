package com.example.fitallinproj.model

import androidx.room.ColumnInfo

data class PastoSuggerimento (
    val descrizione: String,
    val calorie: Int,
    val ultimaData: String,
    val frequenza: Int,
    @ColumnInfo(name = "preferito") val preferito: Boolean
)