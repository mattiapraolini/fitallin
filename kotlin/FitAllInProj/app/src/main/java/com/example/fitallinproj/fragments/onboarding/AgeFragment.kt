package com.example.fitallinproj.fragments.onboarding

import android.app.DatePickerDialog
import android.content.Context
import android.os.Bundle
import android.view.*
import android.widget.Button
import android.widget.EditText
import android.widget.Toast
import androidx.fragment.app.Fragment
import androidx.navigation.fragment.findNavController
import androidx.navigation.fragment.navArgs
import com.example.fitallinproj.R
import java.text.SimpleDateFormat
import java.util.*

class AgeFragment : Fragment() {

    private lateinit var dateEditText: EditText
    private var selectedDobInMillis: Long? = null
    private val args: AgeFragmentArgs by navArgs()  // Riceve argomenti con Safe Args

    private val isEditMode: Boolean
        get() = args.isEditMode

    // Usa lo stesso nome SharedPreferences di ProfileFragment
    private val prefsName = "profilePrefs"

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View = inflater.inflate(R.layout.fragment_age, container, false)

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        dateEditText = view.findViewById(R.id.dateEditText)
        val btnNext = view.findViewById<Button>(R.id.buttonNext)

        // Carica la data salvata, se presente, e mostra nel formato leggibile
        val prefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)
        val savedDate = prefs.getString("dateOfBirth", "")
        if (!savedDate.isNullOrEmpty()) {
            val sdfFrom = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault())
            val sdfTo = SimpleDateFormat("dd/MM/yyyy", Locale.getDefault())
            try {
                val date = sdfFrom.parse(savedDate)
                date?.let {
                    dateEditText.setText(sdfTo.format(it))
                    selectedDobInMillis = it.time
                }
            } catch (e: Exception) {
                // Ignora errori di parsing
            }
        }

        if (isEditMode) {
            btnNext.text = getString(R.string.confirm)  // usa la stringa "Conferma"
            btnNext.setOnClickListener {
                if (selectedDobInMillis == null) {
                    Toast.makeText(requireContext(), "Seleziona la data di nascita", Toast.LENGTH_SHORT).show()
                    return@setOnClickListener
                }

                saveDateOfBirth()
                findNavController().navigateUp()
            }
        } else {
            btnNext.text = getString(R.string.next)  // usa la stringa "Avanti"
            btnNext.setOnClickListener {
                if (selectedDobInMillis == null) {
                    Toast.makeText(requireContext(), "Seleziona la data di nascita", Toast.LENGTH_SHORT).show()
                    return@setOnClickListener
                }

                saveDateOfBirth()
                findNavController().navigate(R.id.action_ageFragment_to_lifestyleFragment)
            }
        }

        dateEditText.setOnClickListener {
            showDatePicker()
        }
    }

    private fun saveDateOfBirth() {
        val dobFormatted = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault())
            .format(Date(selectedDobInMillis!!))

        val prefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)
        prefs.edit().putString("dateOfBirth", dobFormatted).apply()
    }

    private fun showDatePicker() {
        val calendar = Calendar.getInstance()

        val datePicker = DatePickerDialog(
            requireContext(),
            { _, year, month, dayOfMonth ->
                val selectedCal = Calendar.getInstance().apply {
                    set(year, month, dayOfMonth)
                }
                selectedDobInMillis = selectedCal.timeInMillis
                val formattedDate = SimpleDateFormat("dd/MM/yyyy", Locale.getDefault())
                    .format(selectedCal.time)
                dateEditText.setText(formattedDate)
            },
            calendar.get(Calendar.YEAR),
            calendar.get(Calendar.MONTH),
            calendar.get(Calendar.DAY_OF_MONTH)
        )

        datePicker.datePicker.maxDate = System.currentTimeMillis()
        datePicker.show()
    }
}

