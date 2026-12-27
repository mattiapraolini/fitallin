package com.example.fitallinproj.fragments.workout

import android.app.AlertDialog
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.util.Log
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.AdapterView
import androidx.core.os.bundleOf
import androidx.core.view.isVisible
import androidx.fragment.app.Fragment
import androidx.fragment.app.setFragmentResultListener
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import androidx.recyclerview.widget.LinearLayoutManager
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.adapter.ManualeAdapter
import com.example.fitallinproj.model.ManualeItem
import com.example.fitallinproj.R
import com.example.fitallinproj.databinding.FragmentManualeBinding
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlin.collections.filter
import kotlin.collections.flatMap
import kotlin.collections.forEach
import kotlin.collections.groupBy
import kotlin.collections.map
import kotlin.collections.plus
import kotlin.collections.sortedBy
import kotlin.collections.toSortedMap
import kotlin.text.CASE_INSENSITIVE_ORDER
import kotlin.text.contains
import kotlin.text.isEmpty
import kotlin.text.lowercase
import kotlin.text.orEmpty
import kotlin.text.trim
import kotlin.to
import kotlin.toString

class ManualeFragment : Fragment() {
    private var _binding: FragmentManualeBinding? = null
    private val binding get() = _binding!!
    private lateinit var adapter: ManualeAdapter
    private lateinit var allExercises: List<Exercise>

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FragmentManualeBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)


        adapter = ManualeAdapter(
            listOf(),
            onExerciseClick = { exerciseItem ->
                ExerciseDetailsBottomSheet.Companion.newIstance(
                    name = exerciseItem.exercise.name,
                    gifUri = exerciseItem.exercise.gifUri.toString(),
                    muscleGroup = exerciseItem.exercise.muscleGroup,
                    description = exerciseItem.exercise.description,
                    isUserCreated = exerciseItem.exercise.isUserCreated,
                    exerciseId = exerciseItem.exercise.id,
                    restSeconds = if(exerciseItem.exercise.isUserCreated)
                        exerciseItem.exercise.restSeconds else exerciseItem.exercise.restSeconds.takeIf{it > 0} ?: 90
                ).show(parentFragmentManager, "ExerciseDetailsBottomSheet")
            },
        )

        setFragmentResultListener("exercise_edit") { _, bundle ->
            val id = bundle.getInt("exerciseId")
            val exercise = allExercises.firstOrNull { it.id == id } ?: return@setFragmentResultListener
            val args = bundleOf(
                AddExerciseFragment.ARG_EXERCISE_ID to exercise.id,
            )
            findNavController().navigate(R.id.action_manualeFragment_to_addExerciseFragment, args)
        }


        setFragmentResultListener("exercise_deleted") { _, bundle ->
            val id = bundle.getInt("exerciseId")
            val exercise =
                allExercises.firstOrNull { it.id == id } ?: return@setFragmentResultListener

            AlertDialog.Builder(requireContext())
                .setTitle("Elimina esercizio")
                .setMessage("Vuoi eliminare l'esercizio \"${exercise.name}\"?")
                .setPositiveButton("Elimina") { _, _ ->
                    eliminaEsercizio(exercise)
                }
                .setNegativeButton("Annulla", null)
                .show()
        }


        setFragmentResultListener("exercise_updated") { _, _ ->
            viewLifecycleOwner.lifecycleScope.launch {
                val db = AppDatabase.Companion.getInstance(requireContext())
                val dao = db.exerciseDao()
                allExercises = withContext(Dispatchers.IO) { dao.getAllExercises() }
                updateList()
            }
        }
        binding.addExercise.setOnClickListener {
            findNavController().navigate(R.id.action_manualeFragment_to_addExerciseFragment)
        }
        setFragmentResultListener( "exercise_added"){_, bundle ->
            viewLifecycleOwner.lifecycleScope.launch {
                val db = AppDatabase.Companion.getInstance(requireContext())
                val dao = db.exerciseDao()
                val updatedList = withContext(Dispatchers.IO) { dao.getAllExercises() }
                withContext(Dispatchers.Main) {
                    allExercises = updatedList
                    updateList()
                }
            }
        }
        binding.recyclerExercises.layoutManager = LinearLayoutManager(requireContext())
        binding.recyclerExercises.adapter = adapter

        // Carica i dati dal DB all'avvio
        viewLifecycleOwner.lifecycleScope.launch {
            val db = AppDatabase.Companion.getInstance(requireContext())
            val dao = db.exerciseDao()
            val count = withContext(Dispatchers.IO) { dao.countExercises() }
            allExercises = withContext(Dispatchers.IO) { dao.getAllExercises() }

            Log.d("ManualeFragment", "countExercises: $count, loaded=${allExercises.size}")
            allExercises.forEach { ex ->
                Log.d("ManualeFragment", "ID=${ex.id} | name=${ex.name} | user=${ex.isUserCreated} | group=${ex.muscleGroup}")
            }
            binding.filterSpinner.setSelection(0, false) // “tutti”
            binding.searchEdit.setText("")
            setupFilterAndSearch()
            updateList()


        }
    }

    // Gestione filtri e ricerca
    private fun setupFilterAndSearch() {
        binding.filterSpinner.onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
            override fun onItemSelected(
                parent: AdapterView<*>?, view: View?, position: Int, id: Long
            ) {
                updateList()
            }
            override fun onNothingSelected(parent: AdapterView<*>?) {}
        }
        binding.searchEdit.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {
                updateList()
            }
            override fun afterTextChanged(s: Editable?) {updateList()}
        })
    }

    private fun updateList() {
        Log.d("ManualeFragment", "updateList() start: query=${binding.searchEdit.text}, spinner=${binding.filterSpinner.selectedItemPosition}")
        val rawQuery = binding.searchEdit.text?.toString().orEmpty()
        val query = rawQuery.toString().trim().lowercase()
        when (binding.filterSpinner.selectedItemPosition) {
            0 -> {
                val base = allExercises
                    .filter { it.name.lowercase().contains(query) || query.isEmpty() }
                    .sortedBy { it.name.lowercase() }

                adapter.submitList(base.map { ManualeItem.ExerciseItem(it) })
            }

            1 -> {
                val base = allExercises
                    .filter { it.name.lowercase().contains(query) || query.isEmpty() }
                val items = base
                    .groupBy { it.muscleGroup }
                    .toSortedMap(String.CASE_INSENSITIVE_ORDER)
                    .flatMap { (group, list) ->
                        listOf(ManualeItem.GroupHeader(group)) +
                                list.sortedBy { it.name.lowercase() }
                                    .map { ManualeItem.ExerciseItem(it) }
                    }
                adapter.submitList(items)
            }

            2 -> {
                val items = allExercises
                    .filter { it.isUserCreated }
                    .filter { query.isEmpty() || it.name.lowercase().contains(query) }
                    .sortedBy { it.name.lowercase() }
                    .map { ManualeItem.ExerciseItem(it) }
                adapter.submitList(items)
            }

        }

        binding.textEmpty.isVisible = adapter.itemCount == 0
    }

    // Eliminazione dal database + aggiornamento lista
    private fun eliminaEsercizio(exercise: Exercise) {
        lifecycleScope.launch {
            val db = AppDatabase.Companion.getInstance(requireContext())
            val dao = db.exerciseDao()
            withContext(Dispatchers.IO) { dao.delete(exercise) }
            allExercises = withContext(Dispatchers.IO) { dao.getAllExercises() }
            updateList()
        }
    }


    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}