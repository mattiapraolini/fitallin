package com.example.fitallinproj.fragments.workout

import android.annotation.SuppressLint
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
import com.example.fitallinproj.adapter.GroupMuscleAdapter
import com.example.fitallinproj.util.MuscleGroups
import com.example.fitallinproj.R
import com.example.fitallinproj.viewmodel.RoutineCreationViewModel
import com.example.fitallinproj.entity.RoutineExerciseCrossRef
import com.example.fitallinproj.databinding.FragmentSelezionaEserciziBinding
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlin.apply
import kotlin.collections.associateBy
import kotlin.collections.filter
import kotlin.collections.filterNot
import kotlin.collections.forEachIndexed
import kotlin.collections.getOrPut
import kotlin.collections.lastIndex
import kotlin.collections.map
import kotlin.collections.maxOfOrNull
import kotlin.collections.set
import kotlin.collections.toList
import kotlin.collections.toTypedArray

class SelezionaEserciziFragment : Fragment() {

    //  binding / vm
    private var _binding: FragmentSelezionaEserciziBinding? = null
    private val binding get() = _binding!!
    private val creationViewModel: RoutineCreationViewModel by activityViewModels()

    // stato pagina
    private lateinit var groupAdapter: GroupMuscleAdapter
    private val exerciseMap = mutableMapOf<Int, Exercise>()      // id -> Exercise
    private var giornoCorrente = 0

    companion object {
        private const val ARG_MODE = "mode"   // "create" | "edit"
    }

    private val isEdit: Boolean
        get() =
            (arguments?.getString(ARG_MODE) ?:
            "create") == "edit"

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?
    ): View {
        _binding = FragmentSelezionaEserciziBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        binding.toolbar.title = if (isEdit) "Modifica scheda" else "Crea nuova scheda"

        if (!isEdit) {
            creationViewModel.preparaScheda()

            if (creationViewModel.schedaPerGiorno.isEmpty()) {
                creationViewModel.preparaScheda()
                aggiornaPagina()
            }
        }

        // Toolbar back
        binding.toolbar.setNavigationOnClickListener { requireActivity().onBackPressedDispatcher.onBackPressed() }
        // Carica esercizi dal DB una volta sola
        viewLifecycleOwner.lifecycleScope.launchWhenStarted {
            val dao = AppDatabase.Companion.getInstance(requireContext()).exerciseDao()
            val all = withContext(Dispatchers.IO) { dao.getAllExercises() }
            exerciseMap.clear()
            exerciseMap.putAll(all.associateBy { it.id })
            aggiornaPagina()
        }

        // Pulsanti
        binding.buttonIndietro.setOnClickListener {
            if (giornoCorrente > 0) {
                giornoCorrente--
                aggiornaPagina()
            } else {
                requireActivity().onBackPressedDispatcher.onBackPressed()
            }
        }

        binding.buttonAvanti.setOnClickListener {
            if (giornoCorrente < creationViewModel.selectedDays.lastIndex) {
                giornoCorrente++
                aggiornaPagina()
            } else {
                // ultimo giorno -> vai a riepilogo se valido
                if (creationViewModel.isSchedaValida()) {
                    findNavController().navigate(R.id.action_selezionaEserciziFragment_to_riepilogoSchedaFragment)
                } else {
                    Toast.makeText(
                        requireContext(),
                        "Completa tutti i giorni con almeno un gruppo e un esercizio.",
                        Toast.LENGTH_LONG
                    ).show()
                }
            }
        }

        binding.buttonAggiungiGruppo.setOnClickListener { showAddMuscleGroupDialog() }
    }

    // UI per giorno corrente

    private fun aggiornaPagina() {
        // Titolo: "Giorno X: <NomeGiorno>"
        val nomeGiorno = creationViewModel.selectedDays[giornoCorrente]
        binding.tvTitolo.text = "Giorno ${giornoCorrente + 1}: $nomeGiorno"

        // Lista gruppi del giorno
        val mappaGruppi =
            creationViewModel.schedaPerGiorno[giornoCorrente]
        val gruppi = mappaGruppi.keys.toList()

        groupAdapter = GroupMuscleAdapter(
            gruppi = gruppi,
            getEserciziDelGruppo = { g -> mappaGruppi[g] ?: emptyList() },
            exerciseMap = exerciseMap,
            onAggiungiEsercizio = { g -> showExercisePicker(g) },
            onRemoveExercise = { g, xref ->
                mappaGruppi[g]?.apply {
                    remove(xref)
                    forEachIndexed { idx, it ->
                        it.order = idx + 1
                    }
                }
                aggiornaPagina()
            },
            onRemoveGroup = { g -> confirmRemoveGroup(g) }
        )

        binding.rvGruppiMuscolari.layoutManager = LinearLayoutManager(requireContext())
        binding.rvGruppiMuscolari.adapter = groupAdapter
    }

    // Aggiunta gruppo muscolare

    private fun showAddMuscleGroupDialog() {
        // Mostra solo i gruppi non ancora presenti oggi
        val giaPresenti = creationViewModel.schedaPerGiorno[giornoCorrente].keys
        val disponibili = MuscleGroups.ALL.filterNot { it in giaPresenti }

        if (disponibili.isEmpty()) {
            Toast.makeText(
                requireContext(),
                "Hai già inserito tutti i gruppi per oggi",
                Toast.LENGTH_SHORT
            ).show()
            return
        }

        val items = disponibili.toTypedArray()
        var selected = 0

        MaterialAlertDialogBuilder(requireContext())
            .setTitle("Aggiungi gruppo")
            .setSingleChoiceItems(items, 0) { _, which -> selected = which }
            .setNegativeButton("Annulla", null)
            .setPositiveButton("Aggiungi") { _, _ ->
                creationViewModel.schedaPerGiorno[giornoCorrente][items[selected]] =
                    mutableListOf()
                aggiornaPagina()
            }
            .show()
    }

    private fun confirmRemoveGroup(group: String) {
        MaterialAlertDialogBuilder(requireContext())
            .setTitle("Rimuovere $group?")
            .setMessage("Verranno rimossi anche gli esercizi di questo gruppo.")
            .setNegativeButton("Annulla", null)
            .setPositiveButton("Rimuovi") { _, _ ->
                creationViewModel.schedaPerGiorno[giornoCorrente].remove(group)
                aggiornaPagina()
            }.show()
    }

    //Selezione esercizio (filtrato per gruppo)

    @SuppressLint("InflateParams")
    private fun showExercisePicker(group: String) {
        val disponibili = exerciseMap.values.filter { it.muscleGroup == group }
        if (disponibili.isEmpty()) {
            Toast.makeText(
                requireContext(),
                "Nessun esercizio disponibile per $group",
                Toast.LENGTH_SHORT
            ).show()
            return
        }
        val labels = disponibili.map { it.name }.toTypedArray()
        var selected = 0

        MaterialAlertDialogBuilder(requireContext())
            .setTitle("Scegli esercizio ($group)")
            .setSingleChoiceItems(labels, 0) { _, which -> selected = which }
            .setNegativeButton("Annulla", null)
            .setPositiveButton("Avanti") { _, _ ->
                val ex = disponibili[selected]
                val isExtra = group.equals(MuscleGroups.EXTRA, ignoreCase = true)
                if(isExtra){
                    val dayMap = creationViewModel.schedaPerGiorno[giornoCorrente]
                    val lista = dayMap.getOrPut(group){
                        mutableListOf()
                    }
                    val nextOrder = (lista.maxOfOrNull { it.order } ?: 0) + 1
                    lista.add(
                        RoutineExerciseCrossRef(
                            routineId = 0,
                            exerciseId = ex.id,
                            order = nextOrder,
                            sets = 1,
                            reps = 1,
                            dayIndex = giornoCorrente
                        )
                    )
                    aggiornaPagina()
                    return@setPositiveButton
                }
                // 1) ascolta il risultato UNA volta
                parentFragmentManager.setFragmentResultListener(
                    InsertSetsRepsDialogFragment.Companion.REQ_KEY, viewLifecycleOwner
                ) { _, bundle ->
                    val sets = bundle.getInt(InsertSetsRepsDialogFragment.Companion.RES_SETS)
                    val reps = bundle.getInt(InsertSetsRepsDialogFragment.Companion.RES_REPS)
                    val dayMap = creationViewModel.schedaPerGiorno[giornoCorrente]
                    val lista = dayMap.getOrPut(group) { mutableListOf() }
                    val nextOrder = (lista.maxOfOrNull { it.order } ?: 0) + 1
                    lista.add(
                        RoutineExerciseCrossRef(
                            routineId = 0,
                            exerciseId = ex.id,
                            order = nextOrder,
                            sets = sets,
                            reps = reps,
                            dayIndex = giornoCorrente
                        )
                    )
                    aggiornaPagina()
                }

                // 2) apri il dialog (con prefill opzionale)
                InsertSetsRepsDialogFragment.Companion
                    .newInstance(title = "Serie × Ripetizioni", prefill = "4x10")
                    .show(parentFragmentManager, "sets_reps")
            }
            .show()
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