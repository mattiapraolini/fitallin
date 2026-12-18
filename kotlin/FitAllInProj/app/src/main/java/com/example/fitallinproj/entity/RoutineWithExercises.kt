package com.example.fitallinproj.entity

import androidx.room.Embedded
import androidx.room.Junction
import androidx.room.Relation

data class RoutineWithExercises(
    @Embedded
val routine: Routine,

    @Relation(
    parentColumn = "id",
    entity = Exercise:: class,
    entityColumn = "id",
    associateBy = Junction(
        value = RoutineExerciseCrossRef::class,
        parentColumn = "routineId",
        entityColumn = "exerciseId"
    )
)
val exercises: List<Exercise>
)