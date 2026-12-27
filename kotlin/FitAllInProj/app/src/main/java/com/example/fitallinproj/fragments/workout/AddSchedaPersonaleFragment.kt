package com.example.fitallinproj.fragments.workout

import android.os.Build
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.annotation.RequiresApi
import androidx.appcompat.app.AppCompatActivity
import androidx.core.os.bundleOf
import androidx.core.widget.addTextChangedListener
import androidx.fragment.app.Fragment
import androidx.fragment.app.activityViewModels
import androidx.navigation.fragment.findNavController
import com.example.fitallinproj.R
import com.example.fitallinproj.databinding.FragmentAddSchedaPersonaleBinding
import com.example.fitallinproj.viewmodel.RoutineCreationViewModel
import com.google.android.material.card.MaterialCardView
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import java.text.Normalizer

class AddSchedaPersonaleFragment: Fragment() {
    private var _binding: FragmentAddSchedaPersonaleBinding? = null
    private val binding get() = _binding!!
    private val creationViewModel: RoutineCreationViewModel by activityViewModels()

    private lateinit var dayCards: List<Pair<MaterialCardView, String>>
    companion object {
        private const val ARG_MODE = "mode"   // "create" | "edit"
    }

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        _binding = FragmentAddSchedaPersonaleBinding.inflate(inflater, container, false)

        val isEdit = arguments?.getString(ARG_MODE) == "edit"
        var title = if(isEdit) "Modifica scheda" else "Crea nuova scheda"
        setupToolbarTitle(title)
        if (isEdit) {
            binding.NomeScheda.setText(creationViewModel.routineName)
        }
        else {
            creationViewModel.reset()
            title = "Crea nuova scheda"}

        return binding.root
    }

    @RequiresApi(Build.VERSION_CODES.VANILLA_ICE_CREAM)
    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        dayCards = listOf(
            binding.cardLunedi to "Lunedi",
            binding.cardMartedi to "Martedi",
            binding.cardMercoledi to "Mercoledi",
            binding.cardGiovedi to "Giovedi",
            binding.cardVenerdi to "Venerdi",
            binding.cardSabato to "Sabato",
            binding.cardDomenica to "Domenica"
        )

        val isEdit = arguments?.getString(ARG_MODE) == "edit"
        if(isEdit){
            precheckDays(creationViewModel.selectedDays)
        }

        dayCards.forEach{ (card, _) ->
            card.setOnClickListener{
                card.isChecked = !card.isChecked
                validateInputs()
            }

        }
        binding.NomeScheda.addTextChangedListener {validateInputs()}
        binding.buttonAvanti.setOnClickListener{
            val currentMode = if (isEdit) "edit" else "create"
            creationViewModel.routineName = binding.NomeScheda.text?.toString()?.trim().toString()
            creationViewModel.selectedDays.clear()
            creationViewModel.selectedDays.addAll(dayCards.filter {(card, _) -> card.isChecked}.map { (_, label) -> label})
            if(isEdit) {
                creationViewModel.ensureSizeMatchesDays()
            }
            else {
                creationViewModel.preparaScheda()
            }
            findNavController().navigate(
                R.id.action_addSchedaPersonaleFragment_to_selezionaEserciziFragment,
                bundleOf("mode" to currentMode)
            )
        }
        binding.buttonAnnulla.setOnClickListener{
            MaterialAlertDialogBuilder(requireContext())
                .setTitle("Annulla Creazione Scheda")
                .setMessage("Vuoi annullare la creazione della scheda?")
                .setPositiveButton("Si") {_, _ -> findNavController().navigate(R.id.action_addSchedaPersonaleFragment_to_schedeFragment) }
                .setNegativeButton("No", null)
                .show()
        }
    }

    private fun setupToolbarTitle(title: String){
        (requireActivity() as AppCompatActivity).supportActionBar?.title = title
    }

    private fun validateInputs(){
        val nomeValido = binding.NomeScheda.text?.isNotBlank() == true && binding.NomeScheda.text!!.length <= 30
        val giorniValidi = dayCards.any { (card, _) -> card.isChecked }
        binding.buttonAvanti.isEnabled = nomeValido && giorniValidi
        binding.tilNomeScheda.error = if (!nomeValido) "Nome Obbligatorio (max 30 caratteri" else null
        if (!giorniValidi){
            binding.tvErrorGiorni.visibility = View.VISIBLE
            binding.tvErrorGiorni.text = "Seleziona almeno un giorno d'allenamento"
        } else {
            binding.tvErrorGiorni.visibility = View.GONE
            binding.tvErrorGiorni.text = ""
        }
    }

    private fun norm(s: String): String =
        Normalizer.normalize(s, Normalizer.Form.NFD)
            .replace("\\p{M}+".toRegex(), "")  // rimuove accenti
            .lowercase().trim()


    private fun precheckDays(selected: List<String>) {
        val normSelected = selected.map {norm(it) }.toSet()
        dayCards.forEach { (card, label) ->
            card.isChecked = norm(label) in normSelected

        }
    }

    override fun onDestroyView() {
        super.onDestroyView(); _binding = null
    }
}