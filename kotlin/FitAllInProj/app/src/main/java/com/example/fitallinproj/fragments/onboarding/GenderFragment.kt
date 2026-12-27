package com.example.fitallinproj.fragments.onboarding

import android.content.Context
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import androidx.core.content.edit
import androidx.fragment.app.Fragment
import androidx.navigation.fragment.findNavController
import androidx.navigation.fragment.navArgs
import com.example.fitallinproj.R

class GenderFragment : Fragment() {

    private val args: GenderFragmentArgs by navArgs()
    private val isEditMode get() = args.isEditMode

    private var selectedGender: String? = null

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View = inflater.inflate(R.layout.fragment_gender, container, false)

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        val btnMale = view.findViewById<Button>(R.id.buttonMale)
        val btnFemale = view.findViewById<Button>(R.id.buttonFemale)
        val btnNext = view.findViewById<Button>(R.id.buttonNext)

        val prefs = requireContext().getSharedPreferences("profilePrefs", Context.MODE_PRIVATE)

        // Carica genere salvato e seleziona pulsante se presente
        val savedGender = prefs.getString("gender", null)
        savedGender?.let {
            selectedGender = it
            btnMale.isSelected = it == getString(R.string.gender_male)
            btnFemale.isSelected = it == getString(R.string.gender_female)
            btnNext.isEnabled = true
        } ?: run {
            btnNext.isEnabled = false
        }

        fun select(gender: String) {
            selectedGender = gender
            btnMale.isSelected = gender == getString(R.string.gender_male)
            btnFemale.isSelected = gender == getString(R.string.gender_female)
            btnNext.isEnabled = true
        }

        btnMale.setOnClickListener {
            select(getString(R.string.gender_male))
        }

        btnFemale.setOnClickListener {
            select(getString(R.string.gender_female))
        }

        // Cambia testo bottone in base alla modalità
        if (isEditMode) {
            btnNext.text = getString(R.string.confirm)
        } else {
            btnNext.text = getString(R.string.next)
        }

        btnNext.setOnClickListener {
            if (selectedGender == null) return@setOnClickListener

            // Salva genere in SharedPreferences
            prefs.edit {
                putString("gender", selectedGender)
                apply()
            }

            if (isEditMode) {
                // Torna indietro in modalità modifica profilo
                findNavController().navigateUp()
            } else {
                // Prossimo passo onboarding: AgeFragment
                findNavController().navigate(R.id.action_genderFragment_to_ageFragment)
            }
        }
    }
}


