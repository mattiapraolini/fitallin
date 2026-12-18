package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey

@Entity(tableName = "exercise_set_log",
    foreignKeys = [ForeignKey(entity = ExerciseSession::class, parentColumns = ["id"], childColumns = ["sessionId"], onDelete = ForeignKey.CASCADE)],
    indices = [Index("sessionId")])
data class ExerciseSetLog(
    @PrimaryKey(autoGenerate = true)
    val id: Long = 0,
    val sessionId: Long,
    val workMs: Long,
    val recoveryMs: Long = 0L,
    val setIndex: Int
)
