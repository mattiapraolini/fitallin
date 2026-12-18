package com.example.fitallinproj.util

import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.dto.ExerciseDTO

fun ExerciseDTO.toEntityOrNull(): Exercise? {
    val mg = muscleGroup.toMuscleGroupOrNull() ?: return null
    return Exercise(
        name = name,
        imageUri = imageUri,
        gifUri = gifUri,
        muscleGroup = mg,
        description = description,
        restSeconds = 0
    )
}
