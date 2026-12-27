package com.example.fitallinproj.fragments.workout

import android.annotation.SuppressLint
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import androidx.fragment.app.DialogFragment
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.adapter.MuscleGroupSelectionAdapter
import com.example.fitallinproj.R
import kotlin.let

class MuscleGroupSelectionDialogFragment(
    private val availableGroups: List<String>,
    private val onGroupSelected: (String) -> Unit
) : DialogFragment() {

    private var selectedGroup: String? = null

    @SuppressLint("MissingInflatedId")
    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        val v = inflater.inflate(R.layout.dialog_muscle_group_selection, container, false)

        val recyclerView = v.findViewById<RecyclerView>(R.id.rvGruppiMuscolari)
        val btnConferma = v.findViewById<Button>(R.id.buttonConfermaGruppo)

        // Adapter con callback per selezione
        val adapter = MuscleGroupSelectionAdapter(availableGroups) { group ->
            selectedGroup = group
            btnConferma.isEnabled = true
        }

        recyclerView.layoutManager = LinearLayoutManager(requireContext())
        recyclerView.adapter = adapter

        btnConferma.setOnClickListener {
            selectedGroup?.let { selected ->
                onGroupSelected(selected)
                dismiss()
            }
        }

        return v
    }
}