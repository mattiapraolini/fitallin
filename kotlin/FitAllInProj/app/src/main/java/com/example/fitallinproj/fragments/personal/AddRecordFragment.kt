package com.example.fitallinproj.fragments.personal

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ArrayAdapter
import androidx.fragment.app.Fragment
import androidx.lifecycle.ViewModelProvider
import androidx.navigation.findNavController
import com.example.fitallinproj.R
import com.example.fitallinproj.databinding.FragmentAddRecordBinding
import com.example.fitallinproj.entity.Record
import com.example.fitallinproj.entity.RecordType
import com.example.fitallinproj.viewmodel.RecordViewModel
import com.google.android.material.snackbar.Snackbar
import java.util.Calendar

class AddRecordFragment : Fragment() {

    private var _binding: FragmentAddRecordBinding? = null
    private val binding get() = _binding!!

    private lateinit var recordViewModel: RecordViewModel

    // Tipo di record passato dalla tab: "biometric" o "performance"
    private var recordType: String = "biometric"

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FragmentAddRecordBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        recordViewModel = ViewModelProvider(requireActivity())[RecordViewModel::class.java]

        // Recupera il tipo di record passato come argomento
        arguments?.let {
            recordType = it.getString("recordType", "biometric")
        }

        setupUI()

        binding.saveRecordButton.setOnClickListener {
            saveRecord()
        }
    }

    private fun setupUI() {
        if (recordType == "biometric") {
            // Mostra peso e altezza(+campi opzionali)
            binding.addBiometricLayout.visibility = View.VISIBLE
            binding.addPerformanceLayout.visibility = View.GONE

        } else if (recordType == "performance") {
            // Mostra solo max e esercizio
            binding.addBiometricLayout.visibility = View.GONE
            binding.addPerformanceLayout.visibility = View.VISIBLE

            // Imposta spinner esercizi
            val exercises = resources.getStringArray(R.array.exercise_types)
            val adapter = ArrayAdapter(requireContext(), android.R.layout.simple_spinner_item, exercises)
            adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item)
            binding.recordExercise.adapter = adapter
        }
    }

    private fun saveRecord() {
        val calendar = Calendar.getInstance()

        val weight = if (recordType == "biometric")
            binding.recordWeight.text.toString().toFloatOrNull() ?: run {
                binding.recordWeightLayout.error = "Inserisci un peso valido"
                return
            } else null

        val height = if (recordType == "biometric")
            binding.recordHeight.text.toString().toFloatOrNull() ?: run {
                binding.recordHeightLayout.error = "Inserisci un’altezza valida"
                return
            } else null

        // New optional circumference fields (nullable)
        val waist = if (recordType == "biometric")
            binding.recordWaist.text.toString().toFloatOrNull() else null

        val neck = if (recordType == "biometric")
            binding.recordNeck.text.toString().toFloatOrNull() else null

        val hips = if (recordType == "biometric")
            binding.recordHips.text.toString().toFloatOrNull() else null

        val max = if (recordType == "performance")
            binding.recordMax.text.toString().toFloatOrNull() ?: run {
                binding.recordMaxLayout.error = "Inserisci un massimale valido"
                return
            } else null

        val exercise = if (recordType == "performance")
            binding.recordExercise.selectedItem.toString() else null

        val type = if (recordType == "biometric") RecordType.BIOMETRIC else RecordType.PERFORMANCE

        val record = Record(
            date = calendar.timeInMillis,
            weight = weight,
            height = height,
            waist = waist,
            neck = neck,
            hips = hips,
            max = max,
            exercise = exercise,
            type = type
        )

        recordViewModel.addRecord(record)
        Snackbar.make(requireView(), "Misurazione registrata.", Snackbar.LENGTH_SHORT).show()
        view?.findNavController()?.popBackStack()
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}
