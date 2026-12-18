package com.example.fitallinproj.manager

import android.os.SystemClock
import kotlin.math.max
import kotlin.math.min

class ExerciseTimerManager {

    private var workStartRt: Long = 0L
    private var recoveryStartRt: Long = 0L
    private var recoveryTotalMs: Long = 0L
    private var accumulatedWorkMs: Long = 0L
    private var workRunning: Boolean = false

    fun startWorkNow(alreadyMs: Long = 0L): Long {
        accumulatedWorkMs = alreadyMs.coerceAtLeast(0L)
        workStartRt = SystemClock.elapsedRealtime()
        workRunning = true
        return workStartRt
    }

    fun restoreWork(startRt: Long){
        workStartRt = startRt
        workRunning = true
    }

    fun workElapsed(): Long {
        return if (workRunning) {
            max(0L, accumulatedWorkMs + (SystemClock.elapsedRealtime() - workStartRt))
        } else {
            accumulatedWorkMs
        }
    }

    fun pauseWork(): Long{
        if(!workRunning) return accumulatedWorkMs
        val now = SystemClock.elapsedRealtime()
        val delta = (now - workStartRt).coerceAtLeast(0L)
        accumulatedWorkMs += delta
        workRunning = false
        return  accumulatedWorkMs
    }

    fun startRecovery(totalMs: Long): Pair<Long, Long> {
        recoveryStartRt = SystemClock.elapsedRealtime()
        recoveryTotalMs = max(0L, totalMs)
        return recoveryStartRt to recoveryTotalMs
    }

    fun restoreRecovery(startRt: Long, totalMs: Long){
        recoveryStartRt = startRt
        recoveryTotalMs = max(0L, totalMs)
    }

    fun recoveryRemaining(): Long {
        val elapsed = (SystemClock.elapsedRealtime() - recoveryStartRt).coerceAtLeast(0L)
        return (recoveryTotalMs - elapsed).coerceAtLeast(0L)
    }

    fun recoveryElapsed(): Long {
        val elapsed = max(0L, SystemClock.elapsedRealtime() - recoveryStartRt)
        return min(elapsed, recoveryTotalMs)
    }
}