package com.example.fitallinproj.fragments.nutrition

import android.app.TimePickerDialog
import android.content.Context
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.*
import com.example.fitallinproj.R
import com.google.android.material.bottomsheet.BottomSheetDialogFragment
import java.util.*

class DietNotesBottomSheet(
    private val dayName: String? = null,
    private val isTimePickerMode: Boolean = false // true = selezione orario per spuntino
) : BottomSheetDialogFragment() {

    interface OnNoteSavedListener {
        fun onNoteSaved(dayName: String, note: String)
    }

    private var listener: OnNoteSavedListener? = null

    // Elementi UI
    private lateinit var etNotes: EditText
    private lateinit var btnSave: Button
    private lateinit var tvTitle: TextView
    private lateinit var btnSelectTime: Button
    private var selectedHour = -1
    private var selectedMinute = -1

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        val view = inflater.inflate(R.layout.bottom_sheet_diet_notes, container, false)

        tvTitle = view.findViewById(R.id.tvNotesTitle)
        etNotes = view.findViewById(R.id.etNotes)
        btnSave = view.findViewById(R.id.btnSaveNotes)
        btnSelectTime = view.findViewById(R.id.btnSelectTime)

        val sharedPref = requireContext().getSharedPreferences("diet_notes", Context.MODE_PRIVATE)

        if (isTimePickerMode) {
            // Modalità orario spuntino
            tvTitle.text = "Imposta orario pasto"
            etNotes.visibility = View.GONE
            btnSelectTime.visibility = View.VISIBLE
            btnSave.text = "Conferma orario"

            btnSelectTime.setOnClickListener { openTimePicker() }

            btnSave.setOnClickListener {
                if (selectedHour == -1) {
                    Toast.makeText(requireContext(), "Seleziona un orario", Toast.LENGTH_SHORT).show()
                    return@setOnClickListener
                }
                val formatted = String.format("%02d:%02d", selectedHour, selectedMinute)
                parentFragmentManager.setFragmentResult("selectedSnackTime", Bundle().apply {
                    putString("snackTime", formatted)
                })
                dismiss()
            }

        } else {
            // Modalità note giornaliere
            tvTitle.text = "Note giornaliere"
            etNotes.visibility = View.VISIBLE
            btnSelectTime.visibility = View.GONE
            btnSave.text = "Salva"

            etNotes.setText(sharedPref.getString(dayName, ""))

            btnSave.setOnClickListener {
                val noteText = etNotes.text.toString()
                sharedPref.edit().putString(dayName, noteText).apply()
                listener?.onNoteSaved(dayName ?: "", noteText)
                dismiss()
            }
        }

        return view
    }

    private fun openTimePicker() {
        val calendar = Calendar.getInstance()
        val hour = calendar.get(Calendar.HOUR_OF_DAY)
        val minute = calendar.get(Calendar.MINUTE)

        val timePicker = TimePickerDialog(requireContext(), { _, h, m ->
            selectedHour = h
            selectedMinute = m
            Toast.makeText(
                requireContext(),
                String.format("Orario selezionato: %02d:%02d", h, m),
                Toast.LENGTH_SHORT
            ).show()
        }, hour, minute, true)

        timePicker.show()
    }
}
