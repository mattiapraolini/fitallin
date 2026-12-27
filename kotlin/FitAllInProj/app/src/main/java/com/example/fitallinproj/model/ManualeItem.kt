package com.example.fitallinproj.model

import com.example.fitallinproj.entity.Exercise

sealed class ManualeItem {
     data class GroupHeader(val groupName: String) : ManualeItem()
     data class ExerciseItem(val exercise: Exercise) : ManualeItem()
}