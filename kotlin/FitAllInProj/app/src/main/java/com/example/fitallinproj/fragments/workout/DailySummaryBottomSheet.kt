package com.example.fitallinproj.fragments.workout

import android.os.Bundle
import android.util.Log
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.lifecycle.lifecycleScope
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.R
import com.example.fitallinproj.adapter.CompletedAdapter
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.helpers.computeDailyMet
import com.example.fitallinproj.model.CompletedRow
import com.example.fitallinproj.util.formatDuration
import com.example.fitallinproj.util.timeLabelFromMillis
import com.google.android.material.bottomsheet.BottomSheetDialogFragment
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.LocalDate


class DailySummaryBottomSheet : BottomSheetDialogFragment() {

    companion object {
        private const val ARG_EPOCH = "epoch"

        fun newInstance(epochDay: Long) = DailySummaryBottomSheet().apply {
            arguments = Bundle().apply { putLong(ARG_EPOCH, epochDay) }
        }
    }

    // data visualizzata
    private var date: LocalDate = LocalDate.now()

    // UI
    private lateinit var tvDate: TextView
    private lateinit var tvTotals: TextView
    private lateinit var rv: RecyclerView
    private lateinit var adapter: CompletedAdapter
    private lateinit var btnPrevDay: View
    private lateinit var btnNextDay: View

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val epoch = arguments?.getLong(ARG_EPOCH) ?: LocalDate.now().toEpochDay()
        date = LocalDate.ofEpochDay(epoch)
    }

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        val view = inflater.inflate(R.layout.bottom_sheet_daily_summary, container, false)

        tvDate     = view.findViewById(R.id.date)
        tvTotals   = view.findViewById(R.id.totals)
        rv         = view.findViewById(R.id.rvCompleted)
        btnPrevDay = view.findViewById(R.id.btnPrevDay)
        btnNextDay = view.findViewById(R.id.btnNextDay)

        adapter = CompletedAdapter()
        rv.layoutManager = LinearLayoutManager(requireContext())
        rv.adapter = adapter

        btnPrevDay.setOnClickListener {
            date = date.minusDays(1)
            load()
        }

        btnNextDay.setOnClickListener {
            // evita di andare nel futuro
            val today = LocalDate.now()
            if (date.isBefore(today)) {
                date = date.plusDays(1)
                load()
            }
        }

        load()
        return view
    }

    // Navigazione giorni

    private fun updateNavButtons() {
        val today = LocalDate.now()
        val canGoNext = date.isBefore(today) // puoi andare avanti solo se non è oggi/oltre

        btnNextDay.isEnabled = canGoNext
        btnNextDay.alpha = if (canGoNext) 1f else 0.4f

        // Il precedente è sempre abilitato (puoi mettere un limite minimo se vuoi)
        btnPrevDay.isEnabled = true
        btnPrevDay.alpha = 1f
    }

    // Caricamento dati
    private fun load() {
        tvDate.text = "${date.dayOfMonth}/${date.monthValue}/${date.year}"
        updateNavButtons()

        viewLifecycleOwner.lifecycleScope.launch(Dispatchers.IO) {
            val db = AppDatabase.getInstance(requireContext())

            // riepilogo giornaliero globale
            val summary  = db.exerciseSessionDao().getDailySummary(date)
            val stats    = computeDailyMet(db, date)
            Log.d("MET_STATS", "MET-min: ${stats.totalMetMin}, MET-weighted: ${stats.weightedMet}")

            // tutte le sessioni completate in quel giorno
            val sessions = db.exerciseSessionDao().getCompletedSessions(date)

            //  RAGGRUPPO PER ESERCIZIO (multi-sessione per extra)
            val grouped = sessions.groupBy { it.exerciseId }

            val rows = mutableListOf<CompletedRow>()

            for ((exerciseId, list) in grouped) {
                val exercise = db.exerciseDao().getExerciseById(exerciseId)
                val name = exercise?.name ?: "Esercizio $exerciseId"

                val totalWorkMs     = list.sumOf { it.totalWorkMs }
                val totalRecoveryMs = list.sumOf { it.totalRecoveryMs }
                val totalSets       = list.sumOf { it.totalSets }
                val totalSteps      = list.sumOf { it.steps }
                val totalDistanceKm = list.fold(0f) { acc, s -> acc + s.distanceKm }

                // dettagli singole sessioni (per "Vedi sessioni")
                val sessionDetails = list
                    .sortedBy { it.finishedAt ?: it.startedAt }
                    .mapIndexed { index, s ->
                        CompletedRow.SessionDetail(
                            index = index + 1,
                            workMs = s.totalWorkMs,
                            recoveryMs = s.totalRecoveryMs,
                            steps = s.steps,
                            distanceKm = s.distanceKm,
                            timeLabel = timeLabelFromMillis(s.finishedAt ?: s.startedAt)
                        )
                    }

                rows += CompletedRow(
                    exerciseId   = exerciseId,
                    exerciseName = name,
                    muscleGroup = exercise?.muscleGroup.toString(),
                    sets         = if(exercise?.muscleGroup == "Extra") 0 else totalSets,
                    steps        = totalSteps,
                    workMs       = totalWorkMs,
                    recoveryMs   = totalRecoveryMs,
                    distanceKm   = totalDistanceKm,
                    sessions     = sessionDetails
                )
            }

            withContext(Dispatchers.Main) {
                tvTotals.text =
                    "Esercizi: ${summary.nExercises} " +
                            "\nTempo d'esecuzione: ${formatDuration(summary.workMs)} " +
                            "\nTempo di riposo: ${formatDuration(summary.recoveryMs)}" +
                            "\nTempo d'allenamento: ${formatDuration(summary.workMs + summary.recoveryMs)}" +
                            "\nDistanza totale percorsa in Km: ${"%.2f".format(summary.distanceKm)}" +
                            "\nMet giornaliero: ${"%.2f".format(stats.weightedMet)}"

                adapter.submitList(rows)
            }
        }
    }
}