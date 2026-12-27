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

class HomeFragment : Fragment() {
    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        val view = inflater.inflate(R.layout.fragment_home, container, false)

        val profileCard: View = view.findViewById(R.id.profileCard)
        val profileImageView: ImageView = profileCard.findViewById(R.id.cardBackgroundImageView)
        val profileTextView: TextView = profileCard.findViewById(R.id.cardTitleTextView)

        val measurementsCard: View = view.findViewById(R.id.measurementsCard)
        val measurementsImageView: ImageView = measurementsCard.findViewById(R.id.cardBackgroundImageView)
        val measurementsTextView: TextView = measurementsCard.findViewById(R.id.cardTitleTextView)

        val goalsCard: View = view.findViewById(R.id.goalsCard)
        val goalsImageView: ImageView = goalsCard.findViewById(R.id.cardBackgroundImageView)
        val goalsTextView: TextView = goalsCard.findViewById(R.id.cardTitleTextView)

        profileImageView.setImageResource(R.drawable.bg_card_profile_test)
        profileTextView.text = "Il mio Profilo"
        profileCard.setOnClickListener {
            // Naviga al fragment del Profilo
            Navigation.findNavController(it).navigate(R.id.action_homeFragment_to_profileFragment)
        }

        measurementsImageView.setImageResource(R.drawable.bg_card_records_test)
        measurementsTextView.text = "Le mie misurazioni"
        measurementsCard.setOnClickListener {
            // Naviga al fragment delle Misurazioni
            Navigation.findNavController(it).navigate(R.id.action_homeFragment_to_recordsFragment)
        }

        goalsImageView.setImageResource(R.drawable.bg_card_goals_test)
        goalsTextView.text = "I miei obiettivi"
        goalsCard.setOnClickListener {
            // Naviga al fragment degli Obbiettivi
            Navigation.findNavController(it).navigate(R.id.action_homeFragment_to_goalsFragment)
        }

        return view
    }
}