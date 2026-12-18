package com.example.fitallinproj.model

data class Sezione(
    val nomeSezione: String,
    val alimenti: List<Alimento>,
    var isExpanded: Boolean = false // per gestire la fisarmonica
)
