package com.example.fitallinproj.model

sealed class RoutineItem {
         data class DayHeader(val dayName: String) : RoutineItem()
         data class Header(val groupName: String) : RoutineItem()
         data class ExerciseItem (
             val exerciseId: Int,
             val exerciseName: String,
             val sets: Int,
             val reps: Int,
             val imageUri: String? = null,
             val gifUri: String? = null,
             val muscleGroup: String,
             val description: String,
             val editable: Boolean = true,
             val showSetsReps:Boolean = true,
             val restSeconds: Int
         ) : RoutineItem()
     }