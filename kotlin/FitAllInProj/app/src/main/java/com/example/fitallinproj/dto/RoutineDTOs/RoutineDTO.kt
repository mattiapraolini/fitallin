package com.example.fitallinproj.DTO.RoutineDTOs

import com.example.fitallinproj.dto.RoutineDTOs.RoutineDayDTO

data class RoutineDTO(
    val name: String,
    val description: String,
    val days: List<RoutineDayDTO>
)
