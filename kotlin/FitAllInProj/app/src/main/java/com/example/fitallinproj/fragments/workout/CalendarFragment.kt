package com.example.fitallinproj.fragments.workout

import android.app.AlertDialog
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.GridView
import android.widget.ImageView
import android.widget.TextView
import android.widget.Toast
import androidx.core.os.bundleOf
import androidx.fragment.app.Fragment
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import com.example.fitallinproj.R
import com.example.fitallinproj.adapter.CalendarAdapter
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.databinding.FragmentCalendarBinding
import com.example.fitallinproj.model.DayUI
import com.example.fitallinproj.viewmodel.CalendarViewModel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale
import kotlin.text.uppercase
import androidx.fragment.app.activityViewModels
import com.example.fitallinproj.util.formatDuration
import com.google.android.material.dialog.MaterialAlertDialogBuilder

class CalendarFragment : Fragment() {

    private var _binding: FragmentCalendarBinding? = null
    private val binding get() = _binding!!
    private val vm: CalendarViewModel by activityViewModels {
        CalendarViewModel.factory(requireContext())
    }

    private lateinit var grid: GridView
    private lateinit var adapter: CalendarAdapter
    private lateinit var summaryTitle: TextView
    private lateinit var summaryLine: TextView
    private var summaryCard: View? = null
    private var dayCellSizePx: Int = 0

    private var lastSelectedDate: LocalDate? = null

    private companion object {
        const val KEY_SELECTED_EPOCH = "key_selected_epoch"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.getLong(KEY_SELECTED_EPOCH, Long.MIN_VALUE)?.let { epoch ->
            if (epoch != Long.MIN_VALUE) lastSelectedDate = LocalDate.ofEpochDay(epoch)
        }
    }

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        _binding = FragmentCalendarBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        val monthText = view.findViewById<TextView>(R.id.Mese)
        val prevBtn   = view.findViewById<ImageView>(R.id.previousMonth)
        val nextBtn   = view.findViewById<ImageView>(R.id.nextMonth)

        grid = view.findViewById(R.id.calendarGrid)
        summaryTitle = view.findViewById(R.id.summaryTitle)
        summaryLine  = view.findViewById(R.id.summaryLine)
        summaryCard  = (summaryTitle.parent as? View)

        adapter = CalendarAdapter()
        binding.calendarGrid.adapter = adapter
        sizeCalendarAndCells()

        // Ricarica quando cambia la routine preferita
        findNavController().currentBackStackEntry
            ?.savedStateHandle
            ?.getLiveData<Boolean>("routine_preferred")
            ?.observe(viewLifecycleOwner) { changed ->
                if (changed == true) vm.reload()
            }

        // Aggiorna quando si chiude la bottom sheet di dettaglio esercizio
        requireActivity().supportFragmentManager
            .setFragmentResultListener(
                ExerciseDetailsBottomSheet.RESULT_EXERCISE_COMPLETED,
                viewLifecycleOwner
            ) { _, _ ->
                lastSelectedDate?.let { date ->
                    loadDaySummary(date)
                    viewLifecycleOwner.lifecycleScope.launch {
                        val completed = vm.checkAndMarkDayDone(date)
                        if (completed) {
                            val formattedDate =
                                "%02d/%02d/%04d".format(date.dayOfMonth, date.monthValue, date.year)
                            val msg = "Hai completato tutti gli esercizi previsti per oggi " + "$formattedDate. Ben fatto!"
                            MaterialAlertDialogBuilder(requireContext())
                                .setTitle("Allenamento Completato")
                                .setMessage(msg)
                                .setIcon(R.drawable.baseline_check_circle_24)
                                .setCancelable(false)
                                .setPositiveButton("OK", null)
                                .show()

                        }
                    }
                }
            }

        // Tap: seleziona giorno, aggiorna riepilogo e apri scheda del giorno
        binding.calendarGrid.setOnItemClickListener { _, _, position, _ ->
            val cell = adapter.getItem(position) as DayUI
            val date = cell.date ?: return@setOnItemClickListener

            val from = vm.pendingMoveFrom
            val movingGroups = vm.pendingMoveGroups

            //  Siamo in modalità spostamento (origine già scelta)
            if (from != null) {
                val today = LocalDate.now()

                //  NON puoi mai spostare verso un giorno passato
                if (date.isBefore(today)) {
                    Toast.makeText(
                        requireContext(),
                        "Non puoi spostare un allenamento verso un giorno già passato.",
                        Toast.LENGTH_SHORT
                    ).show()
                    return@setOnItemClickListener
                }

                fun fmt(d: LocalDate) = "%02d/%02d/%04d".format(d.dayOfMonth, d.monthValue, d.year)
                val destHasProgram = cell.dayIndex != null
                if (movingGroups == null) {
                    if (destHasProgram) {
                        AlertDialog.Builder(requireContext())
                            .setTitle("Conferma spostamento")
                            .setMessage("Stai spostando l'allenamento del ${fmt(from)} al ${fmt(date)}.\n\n" + "Entrambi i giorni hanno già un programma: procedendo " + "i due allenamenti si scambieranno completamente.\n\n" + "Vuoi continuare?")
                            .setNegativeButton("Annulla") { _, _ ->
                                vm.cancelMove()
                            }
                            .setPositiveButton("Conferma") { _, _ ->
                                vm.moveWorkout(date)
                            }.show()
                    } else {
                        vm.moveWorkout(date)
                    }
                } else {
                    if (destHasProgram) {
                        val groupsText = movingGroups.joinToString(
                            separator = "\n• ",
                            prefix = "• "
                        )
                        AlertDialog.Builder(requireContext())
                            .setTitle("Conferma spostamento gruppi")
                            .setMessage(
                                "Stai spostando i gruppi:\n$groupsText\n\n" +
                                        "dal ${fmt(from)} al ${fmt(date)}.\n\n" +
                                        "Il giorno di destinazione ha già un allenamento: " +
                                        "i gruppi selezionati verranno rimossi dal ${fmt(from)} " +
                                        "e aggiunti al ${fmt(date)} insieme al programma già presente.\n\n" +
                                        "Vuoi continuare?"
                            )
                            .setNegativeButton("Annulla") { _, _ ->
                                vm.cancelMove()
                            }
                            .setPositiveButton("Conferma") { _, _ ->
                                vm.moveWorkout(date)
                            }
                            .show()
                    } else {
                        vm.moveWorkout(date)
                        Toast.makeText(
                            requireContext(),
                            "Allenamento spostato al ${date.dayOfMonth}/${date.monthValue}/${date.year}.",
                            Toast.LENGTH_SHORT
                        ).show()
                        return@setOnItemClickListener
                    }
                }
                return@setOnItemClickListener
            }

            // Modalità normale: selezione giorno + riepilogo + apertura scheda
            lastSelectedDate = date
            loadDaySummary(date)
            updateSummaryCardInteraction(date)

            viewLifecycleOwner.lifecycleScope.launch {
                val db = AppDatabase.getInstance(requireContext())
                val prefs = withContext(Dispatchers.IO) {
                    db.userDao().getPrefs()
                }
                val log = withContext(Dispatchers.IO) {
                    db.workoutDao().getByDate(date)
                }
                val clickedEpoch = date.toEpochDay()
                val since = prefs?.preferredSinceEpochDay
                val currentPreferredId = prefs?.preferredRoutineId ?: vm.preferredRoutineId
                val isBeforePreferredStart = since != null && clickedEpoch < since
                val noHistory = log == null

                if(isBeforePreferredStart && noHistory){
                    val args = bundleOf(
                        RoutineDetailFragment.ARG_ROUTINE_ID to -1,
                        RoutineDetailFragment.ARG_DAY_INDEX to -1,
                        RoutineDetailFragment.ARG_DATE_EPOCH to clickedEpoch,
                        RoutineDetailFragment.ARG_FROM_CALENDAR to true,
                        RoutineDetailFragment.ARG_HIDE_FAB to true
                    )
                    findNavController().navigate(
                        R.id.action_calendarFragment_to_routineDetailFragment, args
                    )
                    return@launch
                }
                val history =
                    log != null && (currentPreferredId == null || log.routineId != currentPreferredId)

                if (history) {
                    val args = bundleOf(
                        WorkoutHistoryFragment.ARG_DATE_EPOCH to date.toEpochDay()
                    )
                    findNavController().navigate(
                        R.id.action_calendarFragment_to_workoutHistoryFragment,
                        args
                    )
                } else {
                    val rid = currentPreferredId
                    val args = if (rid == null) {
                        bundleOf(
                            RoutineDetailFragment.ARG_ROUTINE_ID to -1,
                            RoutineDetailFragment.ARG_DAY_INDEX to -1,
                            RoutineDetailFragment.ARG_DATE_EPOCH to date.toEpochDay(),
                            RoutineDetailFragment.ARG_FROM_CALENDAR to true
                        )
                    } else {
                        bundleOf(
                            RoutineDetailFragment.ARG_ROUTINE_ID to rid,
                            RoutineDetailFragment.ARG_DAY_INDEX to (cell.dayIndex ?: -1),
                            RoutineDetailFragment.ARG_DATE_EPOCH to date.toEpochDay(),
                            RoutineDetailFragment.ARG_FROM_CALENDAR to true
                        )
                    }
                    findNavController().navigate(
                        R.id.action_calendarFragment_to_routineDetailFragment, args
                    )
                }
            }
        }

        // Osserva giorni
        viewLifecycleOwner.lifecycleScope.launch {
            vm.days.collect { items ->
                adapter.submit(items)
                sizeCalendarAndCells()
            }
        }

        // Mese corrente
        val fmt = DateTimeFormatter.ofPattern("MMMM yyyy", Locale.getDefault())
        viewLifecycleOwner.lifecycleScope.launch {
            vm.currentMonth.collect { ym ->
                monthText.text = ym.atDay(1).format(fmt).uppercase()
                sizeCalendarAndCells()
            }
        }

        prevBtn.setOnClickListener { vm.setMonth(vm.currentMonth.value.minusMonths(1)) }
        nextBtn.setOnClickListener { vm.setMonth(vm.currentMonth.value.plusMonths(1)) }

        // Primo caricamento (persistente): se non selezionato nulla, usa oggi
        val initial = lastSelectedDate ?: LocalDate.now()
        lastSelectedDate = initial
        loadDaySummary(initial)
        updateSummaryCardInteraction(initial)
    }

    override fun onResume() {
        super.onResume()
        vm.reload()

        // Ricarica il riepilogo del giorno selezionato quando si torna su questo Fragment
        lastSelectedDate?.let { loadDaySummary(it) }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        lastSelectedDate?.let { outState.putLong(KEY_SELECTED_EPOCH, it.toEpochDay()) }
    }

    private fun loadDaySummary(date: LocalDate) {
        binding.summaryTitle.text = "Riepilogo ${date.dayOfMonth}/${date.monthValue}/${date.year}"
        viewLifecycleOwner.lifecycleScope.launch(Dispatchers.IO) {
            val db = AppDatabase.getInstance(requireContext())
            val summary = db.exerciseSessionDao().getDailySummary(date)
            withContext(Dispatchers.Main) {
                binding.summaryLine.text =
                    "Esercizi: ${summary.nExercises} • Tempo d'esecuzione: ${formatDuration(summary.workMs)} • Tempo di riposo: ${formatDuration(summary.recoveryMs)} • Tempo totale: ${formatDuration(summary.workMs + summary.recoveryMs)}"
            }
        }
    }

    private fun updateSummaryCardInteraction(date: LocalDate) {
        val today = LocalDate.now()
        val enabled = !date.isAfter(today)
        summaryCard?.isEnabled = enabled
        summaryCard?.alpha = if (enabled) 1f else 0.6f
        summaryCard?.setOnClickListener(
            if (enabled) {
                View.OnClickListener {
                    DailySummaryBottomSheet.newInstance(date.toEpochDay())
                        .show(parentFragmentManager, "daily_summary")
                }
            } else null
        )
    }

    private fun sizeCalendarAndCells() {
        // aspetta che il GridView abbia una larghezza valida
        binding.calendarGrid.post {
            val grid = binding.calendarGrid
            if (grid.width == 0) return@post

            val columns = 7
            val rows = 6 // mostriamo sempre 6 settimane, niente scroll

            val totalW = grid.width - grid.paddingLeft - grid.paddingRight
            val hSpacing = grid.horizontalSpacing
            val vSpacing = grid.verticalSpacing

            // cella quadrata calcolata dalla larghezza disponibile
            val cell = (totalW - (columns - 1) * hSpacing) / columns
            dayCellSizePx = cell

            // fissa l’altezza del GridView a 6 righe esatte
            val height = grid.paddingTop + grid.paddingBottom +
                    rows * cell + (rows - 1) * vSpacing

            val lp = grid.layoutParams
            if (lp.height != height) {
                lp.height = height
                grid.layoutParams = lp
            }

            // comunica all'adapter la nuova dimensione cella
            adapter.setCellSize(dayCellSizePx)
        }
    }

    override fun onDestroyView(){
        super.onDestroyView()
        _binding = null
    }
}