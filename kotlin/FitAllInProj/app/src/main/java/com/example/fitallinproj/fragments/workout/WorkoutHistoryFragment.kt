package com.example.fitallinproj.fragments.workout


import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import androidx.fragment.app.Fragment
import androidx.lifecycle.lifecycleScope
import androidx.recyclerview.widget.LinearLayoutManager
import com.example.fitallinproj.adapter.RoutineAdapter
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.databinding.FragmentRoutineDetailBinding
import com.example.fitallinproj.entity.ExerciseSession
import com.example.fitallinproj.model.RoutineItem
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale

class WorkoutHistoryFragment : Fragment() {

    companion object {
        // deve coincidere con android:name="date" nel root_graph
        const val ARG_DATE_EPOCH = "date"
    }

    private var _binding: FragmentRoutineDetailBinding? = null
    private val binding get() = _binding!!

    private lateinit var adapter: RoutineAdapter

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FragmentRoutineDetailBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        val epoch = requireArguments().getLong(ARG_DATE_EPOCH, 0L)
        if (epoch == 0L) {
            Toast.makeText(requireContext(), "Data non valida.", Toast.LENGTH_SHORT).show()
            requireActivity().onBackPressedDispatcher.onBackPressed()
            return
        }

        val date = LocalDate.ofEpochDay(epoch)

        (requireActivity() as AppCompatActivity).supportActionBar?.title =
            "Allenamento del ${"%02d/%02d/%04d".format(date.dayOfMonth, date.monthValue, date.year)}"

        val dayFmt = DateTimeFormatter.ofPattern("dd/MM/yyyy", Locale.getDefault())
        binding.dayHeaderContainer.visibility = View.VISIBLE
        binding.headerDate.text = "Storico allenamento"
        binding.headerWeekday.text = date.format(dayFmt)

        binding.emptyDayGroup.visibility = View.GONE
        binding.fabAdd.visibility = View.GONE

        adapter = RoutineAdapter(
            items = emptyList(),
            activity = requireActivity(),
            fromCalendar = false,   // storico -> niente log nuovo
            dateEpoch = epoch
        )

        binding.recyclerViewRoutineDetail.layoutManager = LinearLayoutManager(requireContext())
        binding.recyclerViewRoutineDetail.adapter = adapter

        loadHistory(date)
    }

    private fun loadHistory(date: LocalDate) {
        viewLifecycleOwner.lifecycleScope.launch {
            val db = AppDatabase.getInstance(requireContext())

            // prendo TUTTE le sessioni loggate per quel giorno
            val sessions: List<ExerciseSession> = withContext(Dispatchers.IO) {
                db.exerciseSessionDao().getSessionByDate(date)
            }

            // se proprio non c'è nulla -> giorno libero
            if (sessions.isEmpty()) {
                binding.emptyDayGroup.visibility = View.VISIBLE
                binding.recyclerViewRoutineDetail.visibility = View.GONE
                return@launch
            }

            // esercizi coinvolti
            val exerciseIds = sessions.map { it.exerciseId }.distinct()
            val exercisesById = withContext(Dispatchers.IO) {
                db.routineDao().getExercisesByIds(exerciseIds)
            }.associateBy { it.id }


            // costruiamo righe “logiche”
            data class Row(
                val groupName: String,
                val name: String,
                val exerciseId: Int,
                val imageUri: String?,
                val gifUri: String?,
                val description: String,
                val sets: Int,
                val reps: Int,
                val showSets: Boolean
            )

            val rows: List<Row> = sessions.mapNotNull { s ->
                val ex = exercisesById[s.exerciseId] ?: return@mapNotNull null

                val isExtra = ex.muscleGroup.equals("Extra", ignoreCase = true)

                val sets = s.totalSets
                val reps = s.totalReps

                // Mostra "4 x 10" solo se NON è extra e abbiamo valori sensati
                val show = !isExtra && sets > 0 && reps > 0

                Row(
                    groupName = ex.muscleGroup,
                    name = ex.name,
                    exerciseId = ex.id,
                    imageUri = ex.imageUri,
                    gifUri = ex.gifUri,
                    description = ex.description,
                    sets = sets,
                    reps = reps,
                    showSets = show
                )
            }

            if (rows.isEmpty()) {
                binding.emptyDayGroup.visibility = View.VISIBLE
                binding.recyclerViewRoutineDetail.visibility = View.GONE
                return@launch
            }

            // gruppi per gruppo muscolare
            val grouped = rows.groupBy { it.groupName }
                .toSortedMap(String.CASE_INSENSITIVE_ORDER)

            val items = mutableListOf<RoutineItem>()
            for ((group, list) in grouped) {
                items += RoutineItem.Header(group)
                list.forEach { r ->
                    items += RoutineItem.ExerciseItem(
                        exerciseId   = r.exerciseId,
                        exerciseName = r.name,
                        sets         = r.sets,
                        reps         = r.reps,
                        imageUri     = r.imageUri,
                        gifUri       = r.gifUri,
                        muscleGroup  = r.groupName,
                        description  = r.description,
                        editable     = false,          // storico → sola lettura
                        showSetsReps = r.showSets,
                        restSeconds  = 0
                    )
                }
            }

            adapter.updateItems(items)
            binding.emptyDayGroup.visibility = View.GONE
            binding.recyclerViewRoutineDetail.visibility = View.VISIBLE
        }
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}