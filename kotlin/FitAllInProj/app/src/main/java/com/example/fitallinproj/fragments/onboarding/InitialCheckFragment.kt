package com.example.fitallinproj.fragments.onboarding

import android.content.Context
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import com.example.fitallinproj.R
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

class InitialCheckFragment : Fragment() {

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        return inflater.inflate(R.layout.fragment_initial_check, container, false)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        // Simuliamo un piccolo delay di splash, opzionale
        lifecycleScope.launch {
            delay(1000) // opzionale per effetto splash

            val sharedPrefs = requireContext().getSharedPreferences("user_prefs", Context.MODE_PRIVATE)
            val isInitialized = sharedPrefs.getBoolean("user_initialized", false)

            if (isInitialized) {
                // Profilo già creato → vai a main_graph (es. homeFragment)
                findNavController().navigate(R.id.action_initialCheck_to_main_graph)
            } else {
                // Primo accesso → onboarding
                findNavController().navigate(R.id.action_initialCheckFragment_to_genderFragment)
            }
        }
    }
}
