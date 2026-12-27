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

class WorkoutFragment : Fragment() {
    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        val view = inflater.inflate(R.layout.fragment_workout, container, false)

        val calendarCard: View = view.findViewById(R.id.cardCalendar)
        val calendarCardImageView: ImageView = calendarCard.findViewById(R.id.cardBackgroundImageView)
        val calendarCardTextView: TextView = calendarCard.findViewById(R.id.cardTitleTextView)

        val workoutCard: View = view.findViewById(R.id.cardWorkout)
        val workoutImageView: ImageView = workoutCard.findViewById(R.id.cardBackgroundImageView)
        val workoutTextView: TextView = workoutCard.findViewById(R.id.cardTitleTextView)

        val manualeCard: View = view.findViewById(R.id.cardManuale)
        val manualeImageView: ImageView = manualeCard.findViewById(R.id.cardBackgroundImageView)
        val manualeTextView: TextView = manualeCard.findViewById(R.id.cardTitleTextView)

        calendarCardImageView.setImageResource(R.drawable.routine_bg)
        calendarCardTextView.text = "La mia routine"
        calendarCard.setOnClickListener {
            // Naviga al fragment del calendario d'allenamento
            Navigation.findNavController(it).navigate(R.id.action_workoutFragment_to_calendarFragment)
        }

        workoutImageView.setImageResource(R.drawable.workout_journal_bg)
        workoutTextView.text = "Programmi di allenamento"
        workoutCard.setOnClickListener {
            // Naviga al fragment delle schede d'allenamento
            Navigation.findNavController(it).navigate(R.id.action_workoutFragment_to_schedeFragment)
        }

        manualeImageView.setImageResource(R.drawable.tutorial_bg)
        manualeTextView.text = "Manuale Degli Esercizi"
        manualeCard.setOnClickListener {
            // Naviga al fragment del manuale degli esercizi
            Navigation.findNavController(it).navigate(R.id.action_workoutFragment_to_tutorialFragment)
        }

        return view
    }
}