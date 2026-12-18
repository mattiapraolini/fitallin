package com.example.fitallinproj

import com.example.fitallinproj.helpers.MacroCalculation
import com.example.fitallinproj.model.Alimento
import org.junit.Assert.assertEquals
import org.junit.Test

class MacroCalculationUnitTest {
    // Test 1: Caso standard con unità in grammi
    @Test
    fun `calculateNutrition calcola correttamente con grammi`() {
        val lookup = mapOf(
            "Pane integrale" to Alimento(
                nome = "Pane integrale",
                kcal = 224.0,
                proteine = 7.5,
                grassi = 1.3,
                carboidrati = 48.5
            )
        )

        // Calcolo i valori nutrizionali di 50 grammi di pane integrale
        val result = MacroCalculation.calculateNutrition(
            foodName = "Pane integrale",
            quantity = 50.0,
            unit = "g",
            lookup = lookup
        )
        // Fattore di conversione da 100 grammi nella quantità richiesta 50 grammi
        val factor = 50.0 / 100.0

        // Verifica che i macro vengono scalati correttamente
        assertEquals(224.0 * factor, result["kcal"])
        assertEquals(7.5 * factor, result["proteine"])
        assertEquals(1.3 * factor, result["grassi"])
        assertEquals(48.5 * factor, result["carboidrati"])
    }

    // Test 2: Caso con alimento non trovato
    @Test
    fun `calculateNutrition ritorna tutti zero se alimento non trovato`() {
        val emptyLookup = emptyMap<String, Alimento>()

        val result = MacroCalculation.calculateNutrition(
            foodName = "Pizza",
            quantity = 100.0,
            unit = "g",
            lookup = emptyLookup
        )

        assertEquals(0.0, result["kcal"])
        assertEquals(0.0, result["proteine"])
        assertEquals(0.0, result["grassi"])
        assertEquals(0.0, result["carboidrati"])
    }

    // Test 3: Caso con unità in pezzi (pz)
    @Test
    fun `calculateNutrition calcola correttamente con pezzi`() {
        val lookup = mapOf(
            "Uova gallina intero (60g)" to Alimento(
                nome = "Uova gallina intero (60g)",
                kcal = 128.0,
                proteine = 12.4,
                grassi = 8.7,
                carboidrati = 0.0
            )
        )

        val result = MacroCalculation.calculateNutrition(
            foodName = "Uova gallina intero (60g)",
            quantity = 2.0,
            unit = "pz",
            lookup = lookup
        )

        // "pz" = quantity * 100 / 100 = quantity
        val factor = 2.0

        assertEquals(128.0 * factor, result["kcal"])
        assertEquals(12.4 * factor, result["proteine"])
        assertEquals(8.7 * factor, result["grassi"])
        assertEquals(0.0 * factor, result["carboidrati"])
    }
}
