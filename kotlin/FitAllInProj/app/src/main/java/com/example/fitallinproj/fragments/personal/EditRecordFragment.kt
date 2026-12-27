package com.example.fitallinproj.fragments.personal

import android.app.AlertDialog
import android.os.Bundle
import android.view.LayoutInflater
import android.view.Menu
import android.view.MenuInflater
import android.view.MenuItem
import android.view.View
import android.view.ViewGroup
import android.widget.ArrayAdapter
import android.widget.Toast
import androidx.core.view.MenuHost
import androidx.core.view.MenuProvider
import androidx.fragment.app.Fragment
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.ViewModelProvider
import androidx.navigation.findNavController
import androidx.navigation.fragment.navArgs
import com.example.fitallinproj.R
import com.example.fitallinproj.databinding.FragmentEditRecordBinding
import com.example.fitallinproj.entity.Record
import com.example.fitallinproj.entity.RecordType
import com.example.fitallinproj.viewmodel.RecordViewModel

class EditRecordFragment : Fragment(R.layout.fragment_edit_record), MenuProvider {

    private var _binding: FragmentEditRecordBinding? = null
    private val binding get() = _binding!!

    private lateinit var recordViewModel: RecordViewModel
    private lateinit var currentRecord: Record

    private val args: EditRecordFragmentArgs by navArgs()
    private var recordType: String = "biometric" // default

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FragmentEditRecordBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        recordViewModel = ViewModelProvider(requireActivity())[RecordViewModel::class.java]
        currentRecord = args.record!!

        // Determina il tipo in base al campo type
        recordType = when (currentRecord.type) {
            RecordType.BIOMETRIC -> "biometric"
            RecordType.PERFORMANCE -> "performance"
        }

        setupUI()
        setupMenu()

        binding.editRecordFab.setOnClickListener {
            updateRecord()
        }
    }

    private fun setupUI() {
        if (recordType == "biometric") {
            // Mostra peso e altezza (+campi opzionali)
            binding.editBiometricLayout.visibility = View.VISIBLE
            binding.editPerformanceLayout.visibility = View.GONE


            binding.editRecordWeight.setText(currentRecord.weight.toString())
            binding.editRecordHeight.setText(currentRecord.height.toString())
            // CAMPI FACOLTATIVI (Nullable Float)
            // Se il valore è null usa una stringa vuota ("")
            binding.editRecordWaist.setText(currentRecord.waist?.toString() ?: "")
            binding.editRecordNeck.setText(currentRecord.neck?.toString() ?: "")
            binding.editRecordHips.setText(currentRecord.hips?.toString() ?: "")

        } else if (recordType == "performance") {
            // Mostra solo max e tipologia esercizio
            binding.editBiometricLayout.visibility = View.GONE
            binding.editPerformanceLayout.visibility = View.VISIBLE

            binding.editRecordMax.setText(currentRecord.max.toString())

            // Imposta spinner esercizi
            val exercises = resources.getStringArray(R.array.exercise_types)
            val adapter = ArrayAdapter(requireContext(), android.R.layout.simple_spinner_item, exercises)
            adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item)
            binding.editRecordExercise.adapter = adapter

            val exerciseIndex = exercises.indexOf(currentRecord.exercise)
            if (exerciseIndex >= 0) binding.editRecordExercise.setSelection(exerciseIndex)
        }
    }

    // Aggiornamento record
    private fun updateRecord() {
        val updatedRecord = when (currentRecord.type) {
            RecordType.BIOMETRIC -> {
                val weight = binding.editRecordWeight.text.toString().toFloatOrNull() ?: run {
                    binding.editRecordWeight.error = "Inserisci un peso valido"
                    return
                }
                val height = binding.editRecordHeight.text.toString().toFloatOrNull() ?: run {
                    binding.editRecordHeight.error = "Inserisci un’altezza valida"
                    return
                }

                val waist = binding.editRecordWaist.text.toString().toFloatOrNull()
                val neck = binding.editRecordNeck.text.toString().toFloatOrNull()
                val hips = binding.editRecordHips.text.toString().toFloatOrNull()

                // Copia aggiornando tutti i valori
                currentRecord.copy(
                    weight = weight,
                    height = height,
                    waist = waist,
                    neck = neck,
                    hips = hips
                )
            }
            RecordType.PERFORMANCE -> {
                val max = binding.editRecordMax.text.toString().toFloatOrNull() ?: run {
                    binding.editRecordMax.error = "Inserisci un valore massimale valido"
                    return
                }
                val exercise = binding.editRecordExercise.selectedItem.toString()
                currentRecord.copy(max = max, exercise = exercise)
            }
        }

        recordViewModel.updateRecord(updatedRecord)
        Toast.makeText(requireContext(), "Informazioni aggiornate.", Toast.LENGTH_SHORT).show()
        view?.findNavController()?.popBackStack()
    }

    private fun deleteRecord() {
        AlertDialog.Builder(requireContext()).apply {
            setTitle("Sei sicuro di voler eliminare la misurazione?")
            setMessage("Tutti i valori e le informazioni relative verranno cancellati definitivamente dall'elenco.")
            setPositiveButton("Conferma") { _, _ ->
                recordViewModel.deleteRecord(currentRecord)
                Toast.makeText(context, "Misurazione eliminata correttamente.", Toast.LENGTH_SHORT).show()
                view?.findNavController()?.popBackStack()
            }
            setNegativeButton("Annulla", null)
        }.create().show()
    }

    private fun setupMenu() {
        val menuHost: MenuHost = requireActivity()
        menuHost.addMenuProvider(this, viewLifecycleOwner, Lifecycle.State.RESUMED)
    }

    override fun onCreateMenu(menu: Menu, menuInflater: MenuInflater) {
        menu.clear()
        menuInflater.inflate(R.menu.menu_edit_record, menu)
    }

    override fun onMenuItemSelected(menuItem: MenuItem): Boolean {
        return when (menuItem.itemId) {
            R.id.deleteMenu -> {
                deleteRecord()
                true
            }
            else -> false
        }
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}
