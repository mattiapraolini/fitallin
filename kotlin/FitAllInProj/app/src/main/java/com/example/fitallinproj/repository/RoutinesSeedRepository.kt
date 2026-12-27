package com.example.fitallinproj.repository

import android.content.Context
import android.util.Log
import com.example.fitallinproj.DTO.RoutineDTOs.RoutineDTO
import com.example.fitallinproj.util.JsonUtils
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken

class RoutinesSeedRepository(
    private val appContext: Context
) {
    fun loadFromAssets(fileName: String = "routines.json"): List<RoutineDTO> {
        val json = JsonUtils.loadJsonFromAssets(appContext, fileName)
        val listType = object : TypeToken<List<RoutineDTO>>() {}.type
        val routines: List<RoutineDTO> = Gson().fromJson(json, listType) ?: emptyList()
        Log.d("RoutineSeedRepo", "Caricate ${routines.size} routine da $fileName")
        return routines
    }
}