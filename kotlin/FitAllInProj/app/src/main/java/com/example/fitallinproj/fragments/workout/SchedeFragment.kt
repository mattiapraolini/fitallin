package com.example.fitallinproj.fragments.workout

import SchedeAdapter
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.AdapterView
import androidx.core.os.bundleOf
import androidx.core.view.isVisible
import androidx.fragment.app.Fragment
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import androidx.recyclerview.widget.LinearLayoutManager
import com.example.fitallinproj.R
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.databinding.FragmentSchedeBinding
import com.example.fitallinproj.entity.Routine
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class SchedeFragment : Fragment() {

    companion object {
        const val ARG_INITIAL_FILTER = "initialFilter" // 0 = tutte, 1 = create da te
    }

    private var _binding: FragmentSchedeBinding? = null
    private val binding get() = _binding!!

    private lateinit var adapter: SchedeAdapter
    private lateinit var allRoutines: List<Routine>

    // per applicare l'initialFilter solo la prima volta
    private var initialFilterApplied = false

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FragmentSchedeBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        adapter = SchedeAdapter(emptyList()) { routine ->
            val bundle = bundleOf("routineId" to routine.id)
            findNavController().navigate(
                R.id.action_schedeFragment_to_routineDetailFragment,
                bundle
            )
        }

        binding.rvSchede.layoutManager = LinearLayoutManager(requireContext())
        binding.rvSchede.adapter = adapter

        // FAB: crea nuova scheda personale
        binding.addScheda.setOnClickListener {
            findNavController().navigate(R.id.action_schedeFragment_to_addSchedaPersonaleFragment)
        }

        setupFilterAndSearch()

        // applica eventuale filtro iniziale passato dal grafico di navigazione
        val initialFilter = arguments?.getInt(ARG_INITIAL_FILTER, 0) ?: 0
        binding.filterSpinner.setSelection(initialFilter, false)
        initialFilterApplied = true

        // primo caricamento
        reloadRoutines()
    }

    override fun onResume() {
        super.onResume()
        // quando torni da creazione/modifica ricarichi dal DB
        reloadRoutines()
    }


    // Ricarica tutte le routine dal DB e aggiorna la lista
    private fun reloadRoutines() {
        viewLifecycleOwner.lifecycleScope.launch {
            val dao = AppDatabase.getInstance(requireContext()).routineDao()
            allRoutines = withContext(Dispatchers.IO) { dao.getAllRoutines() }
            updateList()
        }
    }

    private fun setupFilterAndSearch() {
        binding.filterSpinner.onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
            override fun onItemSelected(
                parent: AdapterView<*>?, view: View?, position: Int, id: Long
            ) {
                // evita il doppio update durante il primissimo setSelection()
                if (!initialFilterApplied) return
                updateList()
            }

            override fun onNothingSelected(parent: AdapterView<*>?) {}
        }

        binding.searchEdit.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {
                updateList()
            }
            override fun afterTextChanged(s: Editable?) { updateList() }
        })
    }

    private fun updateList() {
        if (!this::allRoutines.isInitialized) return

        val query = binding.searchEdit.text?.toString().orEmpty()
            .trim().lowercase()

        val filterPos = binding.filterSpinner.selectedItemPosition
        // 0 = Nome (tutte), 1 = Create da te
        val base = when (filterPos) {
            1 -> allRoutines.filter { !it.isPredefined }   // solo personali
            else -> allRoutines                            // tutte
        }

        val filtered = base
            .filter { query.isEmpty() || it.name.lowercase().contains(query) }
            .sortedBy { it.name.lowercase() }

        adapter.submitList(filtered)
        binding.textEmpty.isVisible = filtered.isEmpty()
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}