package com.example.fitallinproj.model

import androidx.room.Embedded
import androidx.room.Relation
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.entity.RoutineExerciseCrossRef

data class XrefWithExercise(
    @Embedded val xref: RoutineExerciseCrossRef,
    @Relation(
        parentColumn = "exerciseId",
        entityColumn = "id"
    )
    val exercise: Exercise
)