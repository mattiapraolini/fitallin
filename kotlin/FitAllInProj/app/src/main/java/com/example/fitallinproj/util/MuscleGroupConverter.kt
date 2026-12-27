package com.example.fitallinproj.util


fun String.toMuscleGroupOrNull(): String? {
    return when (trim().lowercase()) {
        "petto"     -> MuscleGroups.PETTO
        "schiena"   -> MuscleGroups.SCHIENA
        "spalle"    -> MuscleGroups.SPALLE
        "bicipiti"  -> MuscleGroups.BICIPITI
        "tricipiti" -> MuscleGroups.TRICIPITI
        "gambe"     -> MuscleGroups.GAMBE
        "addome"    -> MuscleGroups.ADDOME
        "extra"     -> MuscleGroups.EXTRA
        else -> null
    }
}