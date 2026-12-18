package com.example.fitallinproj.helpers

import com.example.fitallinproj.model.Alimento

object MacroCalculation {

    fun calculateNutrition(
        foodName: String,
        quantity: Double,
        unit: String,
        lookup: Map<String, Alimento>
    ): Map<String, Double> {

        val alimento = lookup[foodName] ?: return mapOf(
            "kcal" to 0.0,
            "proteine" to 0.0,
            "grassi" to 0.0,
            "carboidrati" to 0.0
        )

        val factor = when (unit) {
            "g"  -> quantity / 100.0
            "ml" -> quantity / 100.0
            "pz" -> quantity * 100.0 / 100.0
            else -> 1.0
        }

        return mapOf(
            "kcal"        to alimento.kcal * factor,
            "proteine"    to alimento.proteine * factor,
            "grassi"      to alimento.grassi * factor,
            "carboidrati" to alimento.carboidrati * factor
        )
    }
}
