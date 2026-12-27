package com.example.fitallinproj.model

import com.example.fitallinproj.entity.Pasto

data class SezionePasti(
    val titolo: String, // Colazione, Pranzo, Cena, ...
    val pasti: List<Pasto> // Lista pasti associati alla sezione
)
