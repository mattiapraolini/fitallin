package com.example.fitallinproj.model

data class DailySummary(
    val nExercises: Int,
    val workMs: Long,
    val recoveryMs: Long,
    val distanceKm: Float
)
