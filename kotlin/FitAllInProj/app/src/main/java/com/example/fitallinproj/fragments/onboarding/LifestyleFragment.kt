package com.example.fitallinproj.fragments.onboarding

import android.content.Context
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.InputMethodManager
import android.widget.ArrayAdapter
import android.widget.AutoCompleteTextView
import android.widget.ImageView
import android.widget.TextView
import androidx.core.content.edit
import androidx.fragment.app.Fragment
import androidx.navigation.fragment.findNavController
import androidx.navigation.fragment.navArgs
import com.example.fitallinproj.R
import com.google.android.material.button.MaterialButton

class LifestyleFragment : Fragment() {

    private lateinit var lifestyleDropdown: AutoCompleteTextView
    private lateinit var lifestyleImage: ImageView
    private lateinit var lifestyleDescription: TextView
    private lateinit var buttonNext: MaterialButton

    private val args: LifestyleFragmentArgs by navArgs()
    private val isEditMode get() = args.isEditMode

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? = inflater.inflate(R.layout.fragment_lifestyle, container, false)

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        lifestyleDropdown = view.findViewById(R.id.spinnerLifestyle)
        lifestyleImage = view.findViewById(R.id.imageLifestyle)
        lifestyleDescription = view.findViewById(R.id.textLifestyleDescription)
        buttonNext = view.findViewById(R.id.buttonNext)

        val prefs = requireContext().getSharedPreferences("profilePrefs", Context.MODE_PRIVATE)
        val lifestyleOptions = resources.getStringArray(R.array.lifestyle_options)

        // Adapter per il dropdown
        val adapter = ArrayAdapter(
            requireContext(),
            android.R.layout.simple_dropdown_item_1line,
            lifestyleOptions
        )
        lifestyleDropdown.setAdapter(adapter)

        // Mostra subito il dropdown al primo tocco o focus (evita doppio click)
        lifestyleDropdown.setOnTouchListener { _, _ ->
            lifestyleDropdown.showDropDown()
            false
        }

        lifestyleDropdown.setOnFocusChangeListener { v, hasFocus ->
            if (hasFocus) {
                lifestyleDropdown.showDropDown()
                // Chiude tastiera se dovesse aprirsi per errore
                val imm = requireContext().getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
                imm.hideSoftInputFromWindow(v.windowToken, 0)
            }
        }

        // Ripristina valore salvato se presente
        val savedLifestyle = prefs.getString("lifestyle", null)
        if (savedLifestyle != null) {
            lifestyleDropdown.setText(savedLifestyle, false)
            updateLifestyleUI(lifestyleOptions.indexOf(savedLifestyle))
        }

        // Imposta il testo del bottone
        buttonNext.text = if (isEditMode) getString(R.string.confirm) else getString(R.string.next)

        // Listener per selezione dal menu
        lifestyleDropdown.setOnItemClickListener { _, _, position, _ ->
            updateLifestyleUI(position)
        }

        // Gestione click "Avanti" o "Conferma"
        buttonNext.setOnClickListener {
            val selectedLifestyle = lifestyleDropdown.text.toString()
            prefs.edit {
                putString("lifestyle", selectedLifestyle)
                apply()
            }

            if (isEditMode) {
                findNavController().navigateUp()
            } else {
                findNavController().navigate(R.id.action_lifestyleFragment_to_confirmStepFragment)
            }
        }
    }

    private fun updateLifestyleUI(position: Int) {
        lifestyleImage.visibility = View.VISIBLE
        lifestyleDescription.visibility = View.VISIBLE

        when (position) {
            0 -> {
                lifestyleImage.setImageResource(R.drawable.lifestyle0)
                lifestyleDescription.text = """
                    Poco o nessun esercizio fisico quotidiano.
                    Passi la maggior parte del tempo seduto (es. lavoro da ufficio)
                    e non svolgi attività sportive regolari.
                """.trimIndent()
            }
            1 -> {
                lifestyleImage.setImageResource(R.drawable.lifestyle1)
                lifestyleDescription.text = """
                    Esegui attività fisica leggera da 1 a 3 volte a settimana
                    oppure cammini/reggi un livello moderato di movimento giornaliero.
                """.trimIndent()
            }
            2 -> {
                lifestyleImage.setImageResource(R.drawable.lifestyle2)
                lifestyleDescription.text = """
                    Ti alleni da 3 a 5 volte a settimana o hai un lavoro che richiede
                    movimento regolare (es. insegnante, commesso, infermiere).
                """.trimIndent()
            }
            3 -> {
                lifestyleImage.setImageResource(R.drawable.lifestyle3)
                lifestyleDescription.text = """
                    Pratichi attività fisica intensa 6-7 giorni a settimana
                    oppure hai un lavoro fisico impegnativo.
                """.trimIndent()
            }
            4 -> {
                lifestyleImage.setImageResource(R.drawable.lifestyle4)
                lifestyleDescription.text = """
                    Attività fisica quotidiana ad alta intensità o lavoro
                    fisicamente molto pesante (es. atleta, muratore, agricoltore).
                """.trimIndent()
            }
        }
    }
}
