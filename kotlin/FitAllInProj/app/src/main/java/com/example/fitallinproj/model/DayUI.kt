package com.example.fitallinproj.model

import java.time.LocalDate

data class DayUI(
    val date: LocalDate?,
    val inMonth: Boolean,
    val scheduled: Boolean,   // da scheda preferita
    val done: Boolean,        // da workout_log
    val past: Boolean,
    val dayIndex: Int?// date < today
)