package com.example.fitallinproj.repository


import android.content.Context
import android.util.Log
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.dto.ExerciseDTO
import com.example.fitallinproj.util.toEntityOrNull
import com.example.fitallinproj.util.JsonUtils
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import kotlin.collections.mapNotNull

class ExercisesSeedRepository(private val appContext: Context){
    fun loadFromAssets(fileName: String = "exercises.json"): List<Exercise> {
        val json = JsonUtils.loadJsonFromAssets(appContext, fileName)
        val listType = object : TypeToken<List<ExerciseDTO>>() {}.type
        val dtos: List<ExerciseDTO> = Gson().fromJson(json, listType) ?: emptyList()
        val entities = dtos.mapNotNull { it.toEntityOrNull() }
        Log.d("ExercisesSeedRepository", "Caricati ${entities.size} esercizi da $fileName")
        return entities
    }
}