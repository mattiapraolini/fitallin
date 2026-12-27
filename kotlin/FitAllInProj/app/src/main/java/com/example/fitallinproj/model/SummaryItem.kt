package com.example.fitallinproj.model

sealed class SummaryItem {
    data class DayHeader(val label: String) : SummaryItem()
    data class GroupHeader(val group: String) : SummaryItem()
    data class ExerciseRow(val name: String, val imageUri: String?, val sets: Int, val reps: Int) : SummaryItem()
}