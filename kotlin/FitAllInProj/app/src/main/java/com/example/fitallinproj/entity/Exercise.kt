package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName= "exercises")
data class Exercise(
    @PrimaryKey(autoGenerate = true)
    val id: Int = 0,

    val name: String,
    val imageUri: String?,
    val gifUri: String?,
    val muscleGroup: String,
    val description: String,
    val isUserCreated: Boolean = false,
    val restSeconds: Int

    )