package com.example.fitallinproj.model

data class CompletedRow(
    val exerciseId: Int,
    val exerciseName: String,
    val muscleGroup: String,
    val sets: Int,
    val steps: Int = 0,
    val workMs: Long,
    val recoveryMs: Long,
    val distanceKm: Float = 0f,
    val sessions: List<SessionDetail> = emptyList()
) {
    data class SessionDetail(
        val index: Int,
        val workMs: Long,
        val recoveryMs: Long,
        val steps: Int = 0,
        val distanceKm: Float = 0f,
        val timeLabel: String?
    )

    val isExtra: Boolean get() = muscleGroup.equals("Extra", ignoreCase = true)
}
