package com.example.fitallinproj.fragments.workout

import android.os.Build
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Toast
import androidx.annotation.RequiresApi
import androidx.core.os.bundleOf
import androidx.core.view.isVisible
import androidx.lifecycle.lifecycleScope
import androidx.recyclerview.widget.LinearLayoutManager
import com.example.fitallinproj.adapter.FreeActivityAdapter
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.databinding.FreeActivityBottomSheetBinding
import com.example.fitallinproj.entity.FreeActivityLog
import com.example.fitallinproj.util.MuscleGroups
import com.google.android.material.bottomsheet.BottomSheetBehavior
import com.google.android.material.bottomsheet.BottomSheetDialog
import com.google.android.material.bottomsheet.BottomSheetDialogFragment
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.LocalDate

class FreeActivityBottomSheet : BottomSheetDialogFragment() {

    companion object {
        const val ARG_DATE_EPOCH = "dateEpoch"
        const val RESULT_KEY = "Attività extra aggiunta con successo"

        fun newInstance(dateEpoch: Long) = FreeActivityBottomSheet().apply {
            arguments = bundleOf(ARG_DATE_EPOCH to dateEpoch)
        }
    }

    private var _binding: FreeActivityBottomSheetBinding? = null
    private val binding get() = _binding!!

    private lateinit var adapter: FreeActivityAdapter

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FreeActivityBottomSheetBinding.inflate(inflater, container, false)
        return binding.root
    }

    @RequiresApi(Build.VERSION_CODES.O)
    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        val dateEpoch = requireArguments().getLong(ARG_DATE_EPOCH, 0L)
        if (dateEpoch == 0L) {
            Toast.makeText(requireContext(), "Data non valida", Toast.LENGTH_SHORT).show()
            dismiss(); return
        }
        val date = LocalDate.ofEpochDay(dateEpoch)

        // RecyclerView + adapter
        adapter = FreeActivityAdapter(onItemClick = { exercise ->
            // salva e chiudi
            viewLifecycleOwner.lifecycleScope.launch(Dispatchers.IO) {
                try {
                    AppDatabase.getInstance(requireContext())
                        .freeActivityDao()
                        .insert(FreeActivityLog(date = date, exerciseId = exercise.id))

                    withContext(Dispatchers.Main) {
                        parentFragmentManager.setFragmentResult(RESULT_KEY, Bundle())
                        dismiss()
                    }
                } catch (t: Throwable) {
                    withContext(Dispatchers.Main) {
                        Toast.makeText(requireContext(), "Errore salvataggio", Toast.LENGTH_SHORT).show()
                    }
                }
            }
        })
        binding.recyclerFreeActivity.layoutManager = LinearLayoutManager(requireContext())
        binding.recyclerFreeActivity.adapter = adapter

        // stato iniziale
        binding.empty.isVisible = false
        binding.recyclerFreeActivity.isVisible = false

        // carica le attività libere dal DB
        viewLifecycleOwner.lifecycleScope.launch(Dispatchers.IO) {
            val list = AppDatabase.getInstance(requireContext())
                .exerciseDao()
                .getExercisesByMuscleGroup(MuscleGroups.EXTRA) // "Attività libera"

            withContext(Dispatchers.Main) {
                if (list.isEmpty()) {
                    binding.empty.isVisible = true
                    binding.recyclerFreeActivity.isVisible = false
                } else {
                    adapter.submit(list) // se usi ListAdapter -> submitList(list)
                    binding.empty.isVisible = false
                    binding.recyclerFreeActivity.isVisible = true
                }
            }
        }
    }

    override fun onStart() {
        super.onStart()
        (dialog as? BottomSheetDialog)?.behavior?.apply {
            state = BottomSheetBehavior.STATE_EXPANDED
            skipCollapsed = true
            isFitToContents = true
        }
    }

    override fun onDestroyView() {
        _binding = null
        super.onDestroyView()
    }
}