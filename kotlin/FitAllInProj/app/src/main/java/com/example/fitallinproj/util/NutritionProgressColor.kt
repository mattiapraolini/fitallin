package com.example.fitallinproj.util

import android.content.Context
import androidx.core.content.ContextCompat
import com.example.fitallinproj.R

enum class KcalProgressMode {
    BMR_SIMPLE,   // SOLO rosso / verde
    TDEE_RANGE    // logica a più colori
}

object NutritionProgressColor {

    fun getKcalProgressColor(
        context: Context,
        kcalTotali: Int,
        bmr: Int,
        tdee: Int,
        mode: KcalProgressMode
    ): Int {

        // stato neutro / dati non disponibili
        if (bmr <= 0 || tdee <= 0) {
            return ContextCompat.getColor(context, android.R.color.darker_gray)
        }

        return when (mode) {

            // BMR con logica SEMPLICE
            KcalProgressMode.BMR_SIMPLE -> {
                if (kcalTotali < bmr) {
                    ContextCompat.getColor(context, android.R.color.holo_red_light)
                } else {
                    ContextCompat.getColor(context, android.R.color.holo_green_light)
                }
            }

            // TDEE con logica a più colori
            KcalProgressMode.TDEE_RANGE -> {

                val tdeeMinus500 = tdee - 500
                val tdeePlus10 = (tdee * 1.10).toInt()
                val tdeePlus20 = (tdee * 1.20).toInt()

                when {
                    kcalTotali < bmr ->
                        ContextCompat.getColor(context, android.R.color.holo_red_light) // Rosso -> Minore del BMR(sotto valori minimi)

                    kcalTotali < tdeeMinus500 ->
                        ContextCompat.getColor(context, android.R.color.holo_orange_dark) // Arancio -> Tra BMR e TDEE - 500

                    kcalTotali < tdee ->
                        ContextCompat.getColor(context, R.color.primary_yellow) // Giallo -> Tra (TDEE-500) e TDEE

                    kcalTotali < tdeePlus10 ->
                        ContextCompat.getColor(context, android.R.color.holo_green_light) // Verde scuro -> Tra TDEE e TDEE+10% (range ideale)

                    kcalTotali < tdeePlus20 ->
                        ContextCompat.getColor(context, R.color.primary_yellow) // Giallo -> Tra TDEE+10/20%

                    else ->
                        ContextCompat.getColor(context, android.R.color.holo_red_dark) // Rosso -> Oltre TDEE + 20%
                }
            }
        }
    }
}
