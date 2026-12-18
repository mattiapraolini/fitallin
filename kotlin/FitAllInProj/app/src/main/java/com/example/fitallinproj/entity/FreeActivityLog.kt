package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.time.LocalDate


@Entity(tableName = "free_activity_log")
data class FreeActivityLog(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val date: LocalDate,
    val exerciseId: Int,

)