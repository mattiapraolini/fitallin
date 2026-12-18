package com.example.fitallinproj.fragments.onboarding

import android.content.Context
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import androidx.fragment.app.Fragment
import androidx.navigation.NavOptions
import androidx.navigation.fragment.findNavController
import com.example.fitallinproj.R

class ConfirmStepFragment : Fragment() {

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        return inflater.inflate(R.layout.fragment_confirm_step, container, false)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        view.findViewById<Button>(R.id.confirmButton).setOnClickListener {
            // Salva il flag che indica che l'onboarding è completato
            val prefs = requireContext().getSharedPreferences("user_prefs", Context.MODE_PRIVATE)
            prefs.edit().putBoolean("user_initialized", true).apply()

            // Naviga al grafo principale eliminando la backstack
            findNavController().navigate(
                R.id.action_ConfirmStepFragment_to_main_graph,
                null,
                NavOptions.Builder()
                    .setPopUpTo(R.id.initialCheckFragment, true) // Rimuove tutto fino all'inizio
                    .build()
            )
        }
    }
}

