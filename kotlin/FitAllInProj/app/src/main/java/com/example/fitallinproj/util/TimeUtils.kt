package com.example.fitallinproj.util

import java.time.Instant
import java.time.ZoneId
import kotlin.text.format

// Durata “intelligente”: < 1h -> mm:ss, ≥ 1h -> H h MM min
    fun formatDuration(ms: Long): String {
        // arrotonda al secondo più vicino
        val totalSeconds = (ms + 500L) / 1000L

        val hours   = totalSeconds / 3600L
        val minutes = (totalSeconds % 3600L) / 60L
        val seconds = totalSeconds % 60L

        return if (hours > 0L) {
            if (minutes == 0L) {
                String.format("%d h", hours)
            } else {
                String.format("%d h %02d min", hours, minutes)
            }
        } else {
            String.format("%02d:%02d", minutes, seconds)
        }
    }

    fun timeLabelFromMillis(millis: Long?): String? {
        if (millis == null || millis <= 0L) return null
        val time = Instant.ofEpochMilli(millis)
        .atZone(ZoneId.systemDefault())
        .toLocalTime()
        return "%02d:%02d".format(time.hour, time.minute)
    }

// ms = millisecondi totali di attività (work + recovery)
    fun formatHhMm(ms: Long): String {
    val totalMinutes = ms / 1000 / 60
    val h = totalMinutes / 60
    val m = totalMinutes % 60

    return when {
        h == 0L && m == 0L -> "0 min"
        h == 0L            -> "$m min"
        m == 0L            -> "$h h"
        else               -> "$h h e $m min"
    }
}
