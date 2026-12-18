package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "routines")
data class Routine(
    @PrimaryKey(autoGenerate = true)
    val id: Int = 0,

    val name: String,
    val description: String? = null,
    val isPredefined: Boolean = false,
    val days: String? = null
)