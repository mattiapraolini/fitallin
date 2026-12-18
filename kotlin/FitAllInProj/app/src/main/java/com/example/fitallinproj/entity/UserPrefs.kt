package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "user_prefs")
data class UserPrefs(
    @PrimaryKey val id: Int = 1,
    val preferredRoutineId: Int? = null,
    val preferredDaysCsv: String? = null, // "MONDAY,WEDNESDAY,FRIDAY" (solo per schede predefinite)
    val preferredSinceEpochDay: Long? = null,
    )