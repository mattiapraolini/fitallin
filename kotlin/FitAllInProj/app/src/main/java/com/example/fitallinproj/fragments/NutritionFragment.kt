package com.example.fitallinproj.fragments

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.fragment.app.Fragment
import androidx.navigation.Navigation
import com.example.fitallinproj.R

class NutritionFragment : Fragment() {
    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        val view = inflater.inflate(R.layout.fragment_nutrition, container, false)

        val profileCard: View = view.findViewById(R.id.nutDataEntryCard)
        val profileImageView: ImageView = profileCard.findViewById(R.id.cardBackgroundImageView)
        val profileTextView: TextView = profileCard.findViewById(R.id.cardTitleTextView)

        val measurementsCard: View = view.findViewById(R.id.dietCard)
        val measurementsImageView: ImageView = measurementsCard.findViewById(R.id.cardBackgroundImageView)
        val measurementsTextView: TextView = measurementsCard.findViewById(R.id.cardTitleTextView)

        val goalsCard: View = view.findViewById(R.id.nutHandbookCard)
        val goalsImageView: ImageView = goalsCard.findViewById(R.id.cardBackgroundImageView)
        val goalsTextView: TextView = goalsCard.findViewById(R.id.cardTitleTextView)

        profileImageView.setImageResource(R.drawable.bg_card_nutdataentry_test)
        profileTextView.text = "Registrazione pasti"
        profileCard.setOnClickListener {
            // Naviga al fragment dei Dati nutrizionali
            Navigation.findNavController(it).navigate(R.id.action_nutritionFragment_to_diarioPastiFragment)
        }

        measurementsImageView.setImageResource(R.drawable.bg_card_diet_test)
        measurementsTextView.text = "La mia dieta"
        measurementsCard.setOnClickListener {
            // Naviga al fragment della Dieta
            Navigation.findNavController(it).navigate(R.id.action_nutritionFragment_to_dietFragment)
        }

        goalsImageView.setImageResource(R.drawable.bg_card_nuthandbook_test)
        goalsTextView.text = "Dizionario alimentare"
        goalsCard.setOnClickListener {
            // Naviga al fragment del Manuale nutrizionale
            Navigation.findNavController(it).navigate(R.id.action_nutritionFragment_to_nutHandbookFragment)
        }

        return view
    }
}