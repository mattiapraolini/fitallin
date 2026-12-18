package com.example.fitallinproj.helpers

import android.content.Context
import android.view.LayoutInflater
import android.view.View
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import com.example.fitallinproj.R
import com.google.android.material.bottomsheet.BottomSheetDialog

fun showStatsBottomSheet(
    context: Context,
    title: String,
    description: String,
    gender: String? = null, // nuovo parametro (Maschio / Femmina)
    extraContent: ((LinearLayout) -> Unit)? = null
) {
    val bottomSheet = BottomSheetDialog(context)
    val view = LayoutInflater.from(context).inflate(R.layout.bottom_sheet_stats, null)
    bottomSheet.setContentView(view)

    val tvTitle = view.findViewById<TextView>(R.id.tvBottomSheetTitle)
    val tvDescription = view.findViewById<TextView>(R.id.tvBottomSheetDescription)
    val imgIllustration = view.findViewById<ImageView>(R.id.imgBottomSheetIllustration)
    val contentLayout = view.findViewById<LinearLayout>(R.id.bottomSheetContent)

    tvTitle.text = title
    tvDescription.text = description

    // Mostra immagine legenda in base al genere
    if (gender != null) {
        val imageRes = when (gender) {
            "Maschio" -> R.drawable.bmi_men_legend_test
            "Femmina" -> R.drawable.bmi_women_legend_test
            else -> null
        }

        if (imageRes != null) {
            imgIllustration.setImageResource(imageRes)
            imgIllustration.visibility = View.VISIBLE
        } else {
            imgIllustration.visibility = View.GONE
        }
    } else {
        imgIllustration.visibility = View.GONE
    }

    // Aggiungi eventuali elementi extra (es. grafico)
    extraContent?.invoke(contentLayout)

    bottomSheet.show()
}

