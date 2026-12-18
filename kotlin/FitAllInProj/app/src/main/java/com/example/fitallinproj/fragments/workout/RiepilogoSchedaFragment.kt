package com.example.fitallinproj.fragments.workout

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import androidx.fragment.app.Fragment
import androidx.fragment.app.activityViewModels
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import androidx.recyclerview.widget.LinearLayoutManager
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.viewmodel.RoutineCreationViewModel
import com.example.fitallinproj.R
import com.example.fitallinproj.adapter.SummaryAdapter
import com.example.fitallinproj.model.SummaryItem
import com.example.fitallinproj.databinding.FragmentRiepilogoSchedaBinding
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlin.collections.associateBy
import kotlin.collections.forEach
import kotlin.collections.orEmpty
import kotlin.collections.plusAssign
import kotlin.collections.sortedBy
import kotlin.collections.withIndex
import kotlin.text.trim

class RiepilogoSchedaFragment : Fragment() {

    private var _binding: FragmentRiepilogoSchedaBinding? = null
    private val binding get() = _binding!!

    private val creationVM: RoutineCreationViewModel by activityViewModels()

    // id -> Exercise (nome + imageUrl)
    private val exerciseMap = mutableMapOf<Int, Exercise>()
    private val adapter = SummaryAdapter()

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?
    ): View {
        _binding = FragmentRiepilogoSchedaBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        // Toolbar
        val titolo = "Riepilogo Scheda - ${creationVM.routineName?: ""}".trim()
        binding.toolbar.title = titolo
        binding.toolbar.setNavigationOnClickListener {
            requireActivity().onBackPressedDispatcher.onBackPressed()
        }

        // RV
        binding.recyclerSummary.layoutManager = LinearLayoutManager(requireContext())
        binding.recyclerSummary.adapter = adapter

        // Carica exercises e popola lista
        viewLifecycleOwner.lifecycleScope.launch {
            val dao = AppDatabase.Companion.getInstance(requireContext()).exerciseDao()
            val all = withContext(Dispatchers.IO) { dao.getAllExercises() }
            exerciseMap.clear()
            exerciseMap.putAll(all.associateBy { it.id })
            adapter.submitList(buildItems())
        }

        // Pulsanti
        binding.buttonIndietro.setOnClickListener {
            requireActivity().onBackPressedDispatcher.onBackPressed()
        }

        binding.buttonSalva.setOnClickListener {
            // Qui salva sul DB ciò che hai in creationVM
            // Suggerito: delega al ViewModel
            viewLifecycleOwner.lifecycleScope.launch {
                if(!creationVM.isSchedaValida()){
                   Toast.makeText(requireContext(), "La scheda non è valida", Toast.LENGTH_SHORT).show()
                    return@launch
                }
                creationVM.salvaScheda(requireContext())
                // Torna alla lista schede personali
                findNavController().navigate(R.id.action_riepilogoSchedaFragment_to_schedeFragment)
            }
        }
    }

    // Costruisce la lista piatta: DayHeader -> GroupHeader -> ExerciseRow
    private fun buildItems(): List<SummaryItem> {
        val out = mutableListOf<SummaryItem>()
        for ((dayIndex, dayLabel) in creationVM.selectedDays.withIndex()) {
            out.plusAssign(SummaryItem.DayHeader(dayLabel))
            val dayMap = creationVM.schedaPerGiorno[dayIndex]
            // Ordina gruppi per nome per stabilità
            dayMap.keys.forEach { group ->
                out.plusAssign(SummaryItem.GroupHeader(group))
                val list = dayMap[group].orEmpty().sortedBy { it.order }
                list.forEach { xref ->
                    val ex = exerciseMap[xref.exerciseId]
                    if(ex != null) {
                        out.plusAssign(
                            SummaryItem.ExerciseRow(
                                name = ex.name,
                                imageUri = ex.imageUri,
                                sets = xref.sets,
                                reps = xref.reps
                            )
                        )
                    }
                }
            }
        }
        return out
    }

    override fun onResume() {
        super.onResume()
        (requireActivity() as AppCompatActivity).supportActionBar?.hide()
    }

    override fun onPause() {
        (requireActivity() as AppCompatActivity).supportActionBar?.show()
        super.onPause()
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}