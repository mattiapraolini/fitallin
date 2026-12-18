package com.example.fitallinproj.helpers

object MetCatalog {

    const val GYM_GENERAL = 5.5
    const val YOGA = 3.0
    const val WALK = 3.3
    const val RUNNING_LIGHT = 7.0
    const val RUNNING_INTENSE = 10.0
    const val TREADMILL = 7.0
}


fun metForExercise(name: String): Double {
    return when {
        name.equals("Corsa leggera", ignoreCase = true) -> MetCatalog.RUNNING_LIGHT
        name.equals("Corsa Intensa", ignoreCase = true) -> MetCatalog.RUNNING_INTENSE
        name.equals("Treadmill", ignoreCase = true) -> MetCatalog.TREADMILL
        name.equals("Yoga", ignoreCase = true) -> MetCatalog.YOGA
        name.equals("Camminata", ignoreCase = true) -> MetCatalog.WALK
        else -> MetCatalog.GYM_GENERAL
    }
}