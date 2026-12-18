package com.example.fitallinproj.util

import com.example.fitallinproj.entity.Routine
import java.time.DayOfWeek

fun routineScheduledWeekdays(
    routine: Routine,
    isPredefined: Boolean,
    preferredDaysCsv: String?
): Set<DayOfWeek> {

    return if (isPredefined) {
        // Predefinita: leggo i giorni scelti e salvati in CSV (es. "MONDAY,WEDNESDAY,FRIDAY")
        val tokens = preferredDaysCsv
            ?.split(",")
            ?.map { it.trim().uppercase() }
            .orEmpty()

        tokens.mapNotNull { name ->
            runCatching { DayOfWeek.valueOf(name) }.getOrNull()
        }.toSet()

    } else {
        // Personale: uso i nomi italiani salvati in routine.days
        routine.days
            ?.split(",")
            ?.map { it.trim().lowercase() }
            ?.mapNotNull {
                when (it) {
                    "lunedi", "lunedì"   -> DayOfWeek.MONDAY
                    "martedi", "martedì" -> DayOfWeek.TUESDAY
                    "mercoledi","mercoledì" -> DayOfWeek.WEDNESDAY
                    "giovedi","giovedì"  -> DayOfWeek.THURSDAY
                    "venerdi","venerdì"  -> DayOfWeek.FRIDAY
                    "sabato"             -> DayOfWeek.SATURDAY
                    "domenica"           -> DayOfWeek.SUNDAY
                    else -> null
                }
            }?.toSet() ?: emptySet()
    }
}
