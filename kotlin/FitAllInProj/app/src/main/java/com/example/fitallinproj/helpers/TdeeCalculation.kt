package com.example.fitallinproj.helpers

object TdeeCalculation {

    fun calculate(
        gender: String,
        age: Int,
        weightKg: Float,
        heightCm: Float,
        lifestyle: String,
        caloriesBurned: Double
    ): Pair<Int, Int> {

        // BMR
        val bmr = if (gender == "Maschio") {
            (10 * weightKg + 6.25 * heightCm - 5 * age + 5).toInt()
        } else {
            (10 * weightKg + 6.25 * heightCm - 5 * age - 161).toInt()
        }

        val lifestyleFactor = when (lifestyle.lowercase().trim()) {
            "sedentario" -> 1.2
            "leggermente attivo" -> 1.375
            "moderatamente attivo" -> 1.55
            "molto attivo" -> 1.725
            "estremamente attivo" -> 1.9
            else -> 1.55
        }

        val tdee = if (caloriesBurned > 0) {
            bmr + caloriesBurned
        } else {
            bmr * lifestyleFactor
        }.toInt().coerceIn(0, 10000)

        return bmr to tdee
    }
}
