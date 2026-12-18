package com.example.fitallinproj.fragments.workout

import android.os.Bundle
import android.view.LayoutInflater
import android.view.Menu
import android.view.MenuInflater
import android.view.MenuItem
import android.view.View
import android.view.ViewGroup
import android.widget.Toast
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import androidx.core.os.bundleOf
import androidx.core.view.MenuProvider
import androidx.fragment.app.Fragment
import androidx.fragment.app.activityViewModels
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import androidx.recyclerview.widget.LinearLayoutManager
import com.example.fitallinproj.R
import com.example.fitallinproj.adapter.RoutineAdapter
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.databinding.FragmentRoutineDetailBinding
import com.example.fitallinproj.entity.UserPrefs
import com.example.fitallinproj.model.RoutineItem
import com.example.fitallinproj.model.XrefWithExercise
import com.example.fitallinproj.util.MuscleGroups
import com.example.fitallinproj.viewmodel.RoutineCreationViewModel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.DayOfWeek
import java.time.LocalDate
import com.example.fitallinproj.viewmodel.CalendarViewModel
import java.time.format.DateTimeFormatter
import java.time.format.TextStyle
import java.util.Locale

class RoutineDetailFragment : Fragment() {

    companion object {
        const val ARG_ROUTINE_ID    = "routineId"
        const val ARG_DAY_INDEX     = "dayIndex"
        const val ARG_DATE_EPOCH    = "dataEpochDay"
        const val ARG_FROM_CALENDAR = "fromCalendar"
        const val ARG_HIDE_FAB = "hide_fab"
        const val RESULT_FREE_ADDED = "Attività extra aggiunta con successo"
    }

    private var _binding: FragmentRoutineDetailBinding? = null
    private val binding get() = _binding!!

    private lateinit var adapter: RoutineAdapter
    private var menuProvider: MenuProvider? = null
    private var routineId: Int = -1
    private var isPredefined: Boolean = false
    private var isPreferred: Boolean = false
    private val vm: RoutineCreationViewModel by activityViewModels()
    private var openedFromCalendar: Boolean = false
    private var routineDayCount: Int = 1
    private var preferredDaysCsvForRoutine : String? = null
    private val calendarVm: CalendarViewModel by activityViewModels{
        CalendarViewModel.factory(requireContext())
    }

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

        routineId          = requireArguments().getInt(ARG_ROUTINE_ID, -1)
        val dayIndexArg    = requireArguments().getInt(ARG_DAY_INDEX, -1)
        val dateEpoch      = requireArguments().getLong(ARG_DATE_EPOCH, 0L)
        openedFromCalendar = requireArguments().getBoolean(ARG_FROM_CALENDAR, false)
        val hideFab = requireArguments().getBoolean(ARG_HIDE_FAB, false)



        adapter = RoutineAdapter(
            items = emptyList(),
            activity = requireActivity(),
            fromCalendar = openedFromCalendar,
            dateEpoch = dateEpoch
        )
        binding.recyclerViewRoutineDetail.layoutManager = LinearLayoutManager(requireContext())
        binding.recyclerViewRoutineDetail.adapter = adapter

        if (routineId <= 0 && openedFromCalendar) {
            (requireActivity() as AppCompatActivity).supportActionBar?.title = "Giorno Libero"
            val epoch = requireArguments().getLong(ARG_DATE_EPOCH, 0L)
            if(epoch != 0L){
                val date = LocalDate.ofEpochDay(epoch)
                binding.dayHeaderContainer.visibility = View.VISIBLE
                val day = DateTimeFormatter.ofPattern("dd/MM/yyyy")
                binding.headerDate.text = date.format(day)
                val weekday = date.dayOfWeek.getDisplayName(TextStyle.FULL, Locale.getDefault())
                binding.headerWeekday.text = weekday.replaceFirstChar {ch ->
                    if (ch.isLowerCase()) ch.titlecase(Locale.getDefault()) else ch.toString()
                }
            } else {
                binding.dayHeaderContainer.visibility = View.GONE
            }
            binding.emptyDayGroup.visibility = View.VISIBLE
            binding.recyclerViewRoutineDetail.visibility = View.GONE
            if(hideFab) {
                binding.fabAdd.visibility = View.GONE
            } else {
                binding.fabAdd.visibility = View.VISIBLE
                binding.fabAdd.setOnClickListener {
                    val epoch = requireArguments().getLong(ARG_DATE_EPOCH, 0L)
                    FreeActivityBottomSheet.newInstance(epoch)
                        .show(childFragmentManager, "free_activity_bottom_sheet")
                }
            }

            childFragmentManager.setFragmentResultListener(
                RESULT_FREE_ADDED, viewLifecycleOwner
            ) { _, _ -> renderFreeDay(dateEpoch) }
            renderFreeDay(dateEpoch)
            return
        }

        // FAB: visibile se arrivo dal calendario (sia giorno libero che con scheda)
        if (openedFromCalendar && !hideFab) {
            binding.fabAdd.visibility = View.VISIBLE
            binding.fabAdd.setOnClickListener {
                FreeActivityBottomSheet.newInstance(dateEpoch)
                    .show(childFragmentManager, "free_activity_bottom_sheet")
            }
        } else {
            binding.fabAdd.visibility = View.GONE
        }

        // Ricarica dopo aggiunta attività libera (sempre, non solo nel giorno libero)
        childFragmentManager.setFragmentResultListener(RESULT_FREE_ADDED, viewLifecycleOwner) { _, _ ->
            loadRoutine(routineId, dayIndexArg)
        }

        childFragmentManager.setFragmentResultListener(ExerciseDetailsBottomSheet.RESULT_EXERCISE_COMPLETED, viewLifecycleOwner) { _, _ ->
            val epoch = requireArguments().getLong(ARG_DATE_EPOCH, 0L)
            findNavController().previousBackStackEntry
                ?.savedStateHandle
                ?.set("day_needs_refresh", epoch)
        }

        loadRoutine(routineId, dayIndexArg)
    }

    private fun setupToolbarActions() {
        menuProvider?.let { requireActivity().removeMenuProvider(it) }
        // mostra le icone solo se NON è predefinita e NON arrivo dal calendario
        val visible = !isPredefined && !openedFromCalendar
        menuProvider = object : MenuProvider {
            override fun onCreateMenu(menu: Menu, inflater: MenuInflater) {
                inflater.inflate(R.menu.menu_scheda, menu)

                menu.findItem(R.id.action_edit)?.isVisible = visible
                menu.findItem(R.id.action_delete)?.isVisible = visible

                val starItem = menu.findItem(R.id.action_set_preferred)
                starItem.icon = ContextCompat.getDrawable(
                    requireContext(),
                    if (isPreferred) R.drawable.outline_favorite_24 else R.drawable.baseline_favorite_border_24
                )
                if (openedFromCalendar) {
                    starItem.isEnabled = false
                    starItem.icon?.alpha = 120
                } else {
                    starItem.isEnabled = true
                    starItem.icon?.alpha = 255
                }

                val moveVisible = openedFromCalendar && routineId > 0
                menu.findItem(R.id.action_move_workout)?.isVisible = moveVisible
                menu.findItem(R.id.action_move_groups)?.isVisible = moveVisible
            }

            override fun onMenuItemSelected(item: MenuItem): Boolean {
                return when (item.itemId) {
                    R.id.action_edit -> {
                        onEditClick(); true
                    }

                    R.id.action_delete -> {
                        confirmDelete(); true
                    }

                    R.id.action_set_preferred -> {
                        if (!openedFromCalendar) setAsPreferred(); true
                    }

                    R.id.action_move_workout -> {
                        onMoveWorkoutClick(); true
                    }

                    R.id.action_move_groups -> {
                        onMoveGroupsClick(); true
                    }

                    else -> false
                }

            }
        }
        requireActivity().addMenuProvider(menuProvider!!, viewLifecycleOwner, Lifecycle.State.RESUMED)
    }

    private fun onEditClick() {
        viewLifecycleOwner.lifecycleScope.launch {
            val db = AppDatabase.getInstance(requireContext())
            val data = withContext(Dispatchers.IO) { db.routineDao().getRoutineWithXrefs(routineId) }
            if (data == null) {
                Toast.makeText(requireContext(), "Routine non trovata", Toast.LENGTH_SHORT).show()
                return@launch
            }
            vm.startData(data)
            findNavController().navigate(
                R.id.action_routineDetailFragment_to_addSchedaPersonaleFragment,
                bundleOf("mode" to "edit")
            )
        }
    }

    private fun confirmDelete() {
        AlertDialog.Builder(requireContext())
            .setTitle("Vuoi eliminare la scheda?")
            .setMessage("Verranno rimossi anche gli esercizi collegati.")
            .setNegativeButton("Annulla", null)
            .setPositiveButton("Elimina") { _, _ -> deleteRoutine() }
            .show()
    }

    private fun deleteRoutine() {
        viewLifecycleOwner.lifecycleScope.launch {
            val db = AppDatabase.getInstance(requireContext())
            withContext(Dispatchers.IO) {
                db.routineDao().deleteXrefsForRoutine(routineId)
                db.routineDao().deleteRoutine(db.routineDao().getRoutineById(routineId)!!)
            }
            findNavController().previousBackStackEntry
                ?.savedStateHandle?.set("routine_deleted", routineId)
            findNavController().popBackStack()
            Toast.makeText(requireContext(), "Scheda eliminata", Toast.LENGTH_SHORT).show()
        }
    }


    private fun onMoveWorkoutClick() {
        val epoch = requireArguments().getLong(ARG_DATE_EPOCH, 0L)
        if (epoch == 0L) {
            Toast.makeText(
                requireContext(),
                "Data non valida per lo spostamento.",
                Toast.LENGTH_SHORT
            ).show()
            return
        }

        val fromDate = LocalDate.ofEpochDay(epoch)

        // Giorno libero (nessun allenamento previsto) -> niente pick mode
        val dayIndexArg = requireArguments().getInt(ARG_DAY_INDEX, -1)
        if (dayIndexArg < 0) {
            Toast.makeText(
                requireContext(),
                "Questo è un giorno libero: non c'è nessun allenamento da spostare.",
                Toast.LENGTH_SHORT
            ).show()
            return
        }

        // Non puoi spostare interamente un allenamento già iniziato
        viewLifecycleOwner.lifecycleScope.launch {
            val db = AppDatabase.getInstance(requireContext())

            val completedAny = withContext(Dispatchers.IO) {
                db.exerciseSessionDao().completedExerciseCount(
                    date = fromDate,
                    extraGroup = "Extra",
                    allowedGroups = MuscleGroups.ALL
                )
            }

            if (completedAny > 0) {
                Toast.makeText(
                    requireContext(),
                    "Allenamento già iniziato: puoi spostare solo i gruppi non ancora eseguiti.",
                    Toast.LENGTH_LONG
                ).show()
                return@launch
            }

            // qui possiamo entrare in pick mode per spostamento intero
            calendarVm.startMove(fromDate)

            Toast.makeText(
                requireContext(),
                "Origine selezionata.\nTocca il giorno di destinazione nel calendario.",
                Toast.LENGTH_LONG
            ).show()

            // Torno al calendario
            findNavController().navigateUp()
        }
    }


    private fun onMoveGroupsClick() {
        val epoch = requireArguments().getLong(ARG_DATE_EPOCH, 0L)
        if (epoch == 0L) {
            Toast.makeText(
                requireContext(),
                "Data non valida per lo spostamento.",
                Toast.LENGTH_SHORT
            ).show()
            return
        }

        val fromDate = LocalDate.ofEpochDay(epoch)

        // giorno libero: dayIndex < 0 -> non deve mostrare i gruppi
        val dayIndexArg = requireArguments().getInt(ARG_DAY_INDEX, -1)
        if (dayIndexArg < 0) {
            Toast.makeText(
                requireContext(),
                "Questo è un giorno libero: non ci sono gruppi da spostare.",
                Toast.LENGTH_SHORT
            ).show()
            return
        }

        //  giorno valido con allenamento -> mostra solo i gruppi reali previsti
        viewLifecycleOwner.lifecycleScope.launch {
            val allGroups = calendarVm.groupsForDay(fromDate)
            val doneGroups = calendarVm.completedGroups(fromDate)

            val groups = allGroups.filter { it !in doneGroups }

            if (allGroups.isEmpty()) {
                Toast.makeText(
                    requireContext(),
                    "Questo è un giorno libero: non ci sono gruppi da spostare.",
                    Toast.LENGTH_SHORT
                ).show()
                return@launch
            }

            if(groups.isEmpty()) {
                Toast.makeText(
                    requireContext(),
                    "Non ci sono gruppi da spostare.",
                    Toast.LENGTH_SHORT
                ).show()
                return@launch
            }

            val checked = BooleanArray(groups.size) { false }

            val dialog = AlertDialog.Builder(requireContext())
                .setTitle("Sposta gruppi")
                .setMultiChoiceItems(groups.toTypedArray(), checked) { _, which, isChecked ->
                    checked[which] = isChecked
                }
                .setNegativeButton("Annulla", null)
                .setPositiveButton("Sposta", null)
                .create()

            dialog.setOnShowListener {
                val positive = dialog.getButton(AlertDialog.BUTTON_POSITIVE)
                positive.setOnClickListener {
                    val chosen = groups.filterIndexed { index, _ -> checked[index] }

                    if (chosen.isEmpty()) {
                        Toast.makeText(
                            requireContext(),
                            "Seleziona almeno un gruppo da spostare.",
                            Toast.LENGTH_SHORT
                        ).show()
                        return@setOnClickListener
                    }

                    calendarVm.startMoveGroups(fromDate, chosen)

                    Toast.makeText(
                        requireContext(),
                        "Origine selezionata.\nOra scegli il giorno di destinazione nel calendario.",
                        Toast.LENGTH_LONG
                    ).show()

                    dialog.dismiss()
                    findNavController().navigateUp()
                }
            }

            dialog.show()
        }
    }

    private fun loadRoutine(routineId: Int, dayIndex: Int = -1) {
        viewLifecycleOwner.lifecycleScope.launch {
            val db = AppDatabase.getInstance(requireContext())

            val data = withContext(Dispatchers.IO) {
                db.routineDao().getRoutineWithXrefs(routineId)
            } ?: run {
                Toast.makeText(requireContext(), "Routine non trovata", Toast.LENGTH_SHORT).show()
                findNavController().navigateUp()
                return@launch
            }

            val prefs = withContext(Dispatchers.IO) { db.userDao().getPrefs() }
            isPredefined = data.routine.isPredefined
            isPreferred  = (prefs?.preferredRoutineId == routineId)
            preferredDaysCsvForRoutine = if (isPreferred) prefs?.preferredDaysCsv else null
            routineDayCount = data.xrefs.map { it.xref.dayIndex }.distinct().size
            if (routineDayCount <= 0) routineDayCount = 1
            setupToolbarActions()

            //data visitata (se vengo dal calendario)
            val visitDate: LocalDate? =
                if (openedFromCalendar) {
                    val epoch = requireArguments().getLong(ARG_DATE_EPOCH, 0L)
                    if (epoch != 0L) LocalDate.ofEpochDay(epoch) else null
                } else null

            if(visitDate != null && openedFromCalendar) {
                binding.dayHeaderContainer.visibility = View.VISIBLE

                val day = DateTimeFormatter.ofPattern("dd/MM/yyyy")
                binding.headerDate.text = visitDate.format(day)

                val weekdayRaw =
                    visitDate.dayOfWeek.getDisplayName(TextStyle.FULL, Locale.getDefault())
                binding.headerWeekday.text = weekdayRaw.replaceFirstChar { ch ->
                    if (ch.isLowerCase()) ch.titlecase(Locale.getDefault()) else ch.toString()
                }
            } else {
                binding.dayHeaderContainer.visibility = View.GONE
            }


            val preferredSinceEpoch = prefs?.preferredSinceEpochDay
            if(openedFromCalendar && visitDate != null && preferredSinceEpoch != null ) {
                val epochVisit = visitDate.toEpochDay()
                if(epochVisit < preferredSinceEpoch) {
                    val hasHistory = withContext(Dispatchers.IO) {
                        val log = db.workoutDao().getByDate(visitDate)
                        val free = db.freeActivityDao().getFreeActivityForDate(visitDate)
                        log != null || free.isNotEmpty()
                    }
                    if(!hasHistory) {
                        (requireActivity() as AppCompatActivity).supportActionBar?.title = "Giorno Libero"
                        renderFreeDay(epochVisit, showFab = false)
                        return@launch
                    }
                }
            }

            // piano esplicito per quella data (workout_plan)
            val groupsFilterRaw: String? = withContext(Dispatchers.IO) {
                visitDate?.let { db.planDao().planByDate(it)?.groups }
            }
            // groupsFilter:
            //  - null  => nessun piano esplicito -> usa routine "normale"
            //  - ""    => giorno libero
            //  - "A,B" => solo questi gruppi
            val groupsFilter: Set<String>? = when (groupsFilterRaw) {
                null -> null
                ""   -> emptySet()
                else -> parseGroups(groupsFilterRaw)
            }

            // Se esiste un piano con groups (non null) consideriamo il giorno "custom":
            // vogliamo mischiare gruppi di più dayIndex -> ignoriamo il dayIndex e
            // ci basiamo solo sui muscleGroup.
            val useFlatByGroups = openedFromCalendar && groupsFilter != null

            // --- XREF DI BASE ---
            val baseXrefs: List<XrefWithExercise> = when {
                useFlatByGroups -> {
                    // prendi TUTTI gli esercizi della routine, di tutti i dayIndex
                    data.xrefs
                }
                openedFromCalendar && dayIndex < 0 -> {
                    // visita da calendario ma giorno libero (nessun dayIndex assegnato)
                    emptyList()
                }
                dayIndex >= 0 -> {
                    // comportamento classico: solo il giorno N della scheda
                    data.xrefs.filter { it.xref.dayIndex == dayIndex }
                }
                else -> data.xrefs
            }

            //  applico eventuale filtro gruppi
            val finalXrefs: List<XrefWithExercise> = when {
                groupsFilter == null -> baseXrefs              // nessun filtro
                groupsFilter.isEmpty() -> emptyList()          // giorno libero
                else -> baseXrefs.filter { x ->
                    groupsFilter.contains(x.exercise.muscleGroup)
                }
            }

            // Etichette giorni: servono solo nella vista "classica" per dayIndex
            val days: List<String> =
                if (!useFlatByGroups && dayIndex >= 0)
                    data.routine.days?.split(",")?.map { it.trim() } ?: emptyList()
                else
                    emptyList()


            val forceLabel: String? = if(useFlatByGroups && visitDate != null) {
                ""
            } else null

            val items = buildRoutineItems(
                xrefs = finalXrefs,
                days = days,
                isPredefined = data.routine.isPredefined,
                forceDayHeaderLabel = forceLabel
            ).toMutableList()

            // Attività libere, come prima
            if (visitDate != null) {
                val freeExercises = withContext(Dispatchers.IO) {
                    db.freeActivityDao().getFreeActivityForDate(visitDate)
                }
                if (freeExercises.isNotEmpty()) {
                    items += RoutineItem.Header("Attività Libera")
                    freeExercises.forEach { ex ->
                        items += RoutineItem.ExerciseItem(
                            exerciseId = ex.id,
                            exerciseName = ex.name,
                            sets = 0, reps = 0,
                            imageUri = ex.imageUri, gifUri = ex.gifUri,
                            muscleGroup = ex.muscleGroup, description = ex.description,
                            editable = false, showSetsReps = false, restSeconds = 0
                        )
                    }
                }
            }

            //UI
            adapter.updateItems(items)

            val title =
                if (openedFromCalendar && finalXrefs.isEmpty() && items.isEmpty())
                    "Giorno Libero"
                else
                    data.routine.name ?: "Routine"

            (requireActivity() as AppCompatActivity).supportActionBar?.title = title

            val showFreeDay =
                openedFromCalendar && finalXrefs.isEmpty() == true && items.isEmpty()
            binding.emptyDayGroup.visibility =
                if (showFreeDay) View.VISIBLE else View.GONE
            binding.recyclerViewRoutineDetail.visibility =
                if (showFreeDay) View.GONE else View.VISIBLE
            binding.fabAdd.visibility =
                if (openedFromCalendar) View.VISIBLE else View.GONE
        }
    }

    // Helper per normalizzare la stringa "Spalle,Schiena"
    private fun parseGroups(csv: String): Set<String> =
        csv.split(',').map { it.trim() }.filter { it.isNotEmpty() }.toSet()

    private fun buildRoutineItems(
        xrefs: List<XrefWithExercise>,
        days: List<String>,
        isPredefined: Boolean,
        forceDayHeaderLabel: String? = null
    ): List<RoutineItem> {
        val out = mutableListOf<RoutineItem>()
        val rows = xrefs.sortedWith(
            compareBy<XrefWithExercise> { it.xref.dayIndex }
                .thenBy { it.xref.order }
                .thenBy { it.exercise.muscleGroup }
        )
        if (rows.isEmpty()) return out

        if (forceDayHeaderLabel != null) {
            if(forceDayHeaderLabel.isNotBlank()) {
                out += RoutineItem.DayHeader(forceDayHeaderLabel)
            }
            val groups = LinkedHashMap<String, MutableList<XrefWithExercise>>()
            rows.forEach { row -> groups.getOrPut(row.exercise.muscleGroup) { mutableListOf() }.add(row) }
            groups.forEach { (group, rowsInGroup) ->
                out += RoutineItem.Header(group)
                rowsInGroup.sortedBy { it.xref.order }.forEach { row ->
                    val ex = row.exercise
                    val restSec = (ex.restSeconds).takeIf { it > 0 } ?: 90
                    out += RoutineItem.ExerciseItem(
                        exerciseId = ex.id,
                        exerciseName = ex.name,
                        sets = row.xref.sets,
                        reps = row.xref.reps,
                        imageUri = ex.imageUri,
                        gifUri = ex.gifUri,
                        muscleGroup = ex.muscleGroup,
                        description = ex.description,
                        editable = !isPredefined,
                        restSeconds = restSec
                    )
                }
            }
            return out
        }

        val byDay: Map<Int, List<XrefWithExercise>> = xrefs.groupBy { it.xref.dayIndex }
        byDay.toSortedMap().forEach { (dayIdx, dayRows) ->
            val dayLabel = days.getOrNull(dayIdx)?.takeIf { it.isNotBlank() } ?: "Giorno ${dayIdx + 1}"
            out += RoutineItem.DayHeader(dayLabel)

            val groups = LinkedHashMap<String, MutableList<XrefWithExercise>>()
            dayRows.sortedBy { it.xref.order }.forEach { row ->
                groups.getOrPut(row.exercise.muscleGroup) { mutableListOf() }.add(row)
            }
            for ((group, rowsInGroup) in groups) {
                out += RoutineItem.Header(group)
                rowsInGroup.sortedBy { it.xref.order }.forEach { row ->
                    val ex = row.exercise
                    val restSec = (ex.restSeconds).takeIf { it > 0} ?: 90
                    out += RoutineItem.ExerciseItem(
                        exerciseId = ex.id,
                        exerciseName = ex.name,
                        sets = row.xref.sets,
                        reps = row.xref.reps,
                        imageUri = ex.imageUri,
                        gifUri = ex.gifUri,
                        muscleGroup = ex.muscleGroup,
                        description = ex.description,
                        editable = !isPredefined,
                        restSeconds = restSec
                    )
                }
            }
        }
        return out
    }

    private fun renderFreeDay(epoch: Long, showFab: Boolean = true) {
        val date = LocalDate.ofEpochDay(epoch)

        viewLifecycleOwner.lifecycleScope.launch {
            val db = AppDatabase.getInstance(requireContext())
            val free = withContext(Dispatchers.IO) {
                db.freeActivityDao().getFreeActivityForDate(date)
            }

            val items = mutableListOf<RoutineItem>()
            if (free.isNotEmpty()) {
                items += RoutineItem.Header("Attività Libera")
                free.forEach { ex ->
                    items += RoutineItem.ExerciseItem(
                        exerciseId   = ex.id,
                        exerciseName = ex.name,
                        sets = 0, reps = 0,
                        imageUri = ex.imageUri, gifUri = ex.gifUri,
                        muscleGroup = ex.muscleGroup,
                        description = ex.description,
                        editable = false,           // non edit da qui
                        showSetsReps = false,
                        restSeconds = 0
                    )
                }
            }

            adapter.updateItems(items)
            val empty = items.isEmpty()
            binding.emptyDayGroup.visibility = if (empty) View.VISIBLE else View.GONE
            binding.recyclerViewRoutineDetail.visibility = if (empty) View.GONE else View.VISIBLE
            binding.fabAdd.visibility = if(showFab) View.VISIBLE else View.GONE
        }
    }

    private fun notifyPrefsChanged() {
        findNavController().previousBackStackEntry
            ?.savedStateHandle?.set("routine_preferred", true)
    }

    private fun setAsPreferred() {
        if (isPredefined) {
            val initialSelected: Set<DayOfWeek> = preferredDaysCsvForRoutine?.split(",")?.mapNotNull {name -> runCatching { DayOfWeek.valueOf(name) }.getOrNull() }
                ?.toSet()
                ?: emptySet()

            showPreferredDaysDialog(minDays = routineDayCount, initiallyChecked = initialSelected) { csv ->
                persistPreferred(csv)
                notifyPrefsChanged()
            }
        } else {
            persistPreferred(null)
            notifyPrefsChanged()
        }
    }

    private fun showPreferredDaysDialog(
        minDays: Int,
        initiallyChecked: Set<DayOfWeek>,
        onPicked: (String) -> Unit) {
        val labels = arrayOf("Lunedì","Martedì","Mercoledì","Giovedì","Venerdì","Sabato","Domenica")
        val enums = arrayOf(
            DayOfWeek.MONDAY, DayOfWeek.TUESDAY, DayOfWeek.WEDNESDAY,
            DayOfWeek.THURSDAY, DayOfWeek.FRIDAY, DayOfWeek.SATURDAY, DayOfWeek.SUNDAY
        )
        val checked = BooleanArray(labels.size) { i -> enums[i] in initiallyChecked }

        val dialog = AlertDialog.Builder(requireContext())
            .setTitle("Scegli i giorni di allenamento")
            .setMultiChoiceItems(labels, checked) { _, which, isChecked -> checked[which] = isChecked }
            .setNegativeButton("Annulla", null)
            .setPositiveButton("Conferma", null)
            .create()

        dialog.setOnShowListener {
            val positive = dialog.getButton(AlertDialog.BUTTON_POSITIVE)
            positive.setOnClickListener {
                val selected = mutableListOf<DayOfWeek>()
                for (i in checked.indices) {
                    if (checked[i]) selected += enums[i]
                }
                if(selected.size < minDays){
                    Toast.makeText(requireContext(), "Devi selezionare almeno $minDays giorni", Toast.LENGTH_SHORT).show()
                    return@setOnClickListener
                }
                val csv = selected.joinToString(",") {it.name}
                onPicked(csv)
                dialog.dismiss()
            }
        }
        dialog.show()
    }

    private fun persistPreferred(daysCsv: String?) {
        viewLifecycleOwner.lifecycleScope.launch {
            val db = AppDatabase.getInstance(requireContext())
            withContext(Dispatchers.IO) {
                val current = db.userDao().getPrefs()
                val todayEpoch = LocalDate.now().toEpochDay()
                val newPrefs = (current ?: UserPrefs(id = 1))
                    .copy(preferredRoutineId = routineId, preferredDaysCsv = daysCsv, preferredSinceEpochDay = todayEpoch)
                db.userDao().upsert(newPrefs)
            }
            isPreferred = true
            setupToolbarActions()
            findNavController().previousBackStackEntry
                ?.savedStateHandle?.set("routine_preferred", true)
            Toast.makeText(requireContext(), "Impostata come scheda preferita", Toast.LENGTH_SHORT).show()
        }
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}