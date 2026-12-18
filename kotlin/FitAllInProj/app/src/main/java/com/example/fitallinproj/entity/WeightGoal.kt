package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "weight_goals")
data class WeightGoal(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val targetWeight: Float,
    val initialWeight: Float? = null,
    val startTimestamp: Long? = null,
    val targetTimestamp: Long? = null,
    val isActive: Boolean = true,
    val createdAt: Long = System.currentTimeMillis()
)
