package com.example.fitallinproj.model

import androidx.room.Embedded
import androidx.room.Relation
import com.example.fitallinproj.entity.Routine
import com.example.fitallinproj.entity.RoutineExerciseCrossRef

data class RoutineWithXrefs(
    @Embedded val routine: Routine,
    @Relation(
        parentColumn = "id",
        entityColumn = "routineId",
        entity = RoutineExerciseCrossRef::class
    )
    val xrefs: List<XrefWithExercise>

)