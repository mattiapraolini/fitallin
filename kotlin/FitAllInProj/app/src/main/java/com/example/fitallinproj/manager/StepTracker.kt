package com.example.fitallinproj.manager

import com.example.fitallinproj.helpers.StepCounter

class StepTracker(
    private val stepCounter: StepCounter?,
    private val stepLengthMeters: Float,
    private var offsetSteps : Int = 0,
    private var tracking: Boolean = false
) {
    fun start(initialSteps: Int, onUpdate: (steps: Int, distanceKm: Float) -> Unit) {
        offsetSteps = initialSteps.coerceAtLeast(0)
        tracking = true
        stepCounter?.start { steps ->
            if (!tracking) return@start
            val totalSteps = steps + offsetSteps
            val distanceKm = totalSteps * stepLengthMeters / 1000f
            onUpdate(totalSteps, distanceKm)
        }

    }

    fun pause(currentSteps: Int) {
        offsetSteps = currentSteps.coerceAtLeast(0)
        tracking = false
        stepCounter?.stop()
    }

    fun stop(){
        stepCounter?.stop()
    }
}