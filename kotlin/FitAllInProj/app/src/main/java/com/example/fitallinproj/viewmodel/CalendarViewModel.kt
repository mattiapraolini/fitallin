package com.example.fitallinproj.viewmodel

import android.content.Context
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import androidx.room.withTransaction
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.WorkoutLog
import com.example.fitallinproj.entity.WorkoutPlan
import com.example.fitallinproj.model.DayUI
import com.example.fitallinproj.util.MuscleGroups
import com.example.fitallinproj.util.routineScheduledWeekdays
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.YearMonth
import kotlin.collections.plusAssign
import kotlin.collections.withIndex

class CalendarViewModel(
    private val db: AppDatabase
) : ViewModel() {

    private val _days = MutableStateFlow<List<DayUI>>(emptyList())
    val days: StateFlow<List<DayUI>> = _days

    private val _currentMonth = MutableStateFlow(YearMonth.now())
    val currentMonth: StateFlow<YearMonth> = _currentMonth

    init {
        viewModelScope.launch { loadMonth(currentMonth.value) }
    }

    var preferredRoutineId: Int? = null
        private set

    fun setMonth(yearMonth: YearMonth) {
        _currentMonth.value = yearMonth
        loadMonth(yearMonth)
    }

    fun reload() = loadMonth(currentMonth.value)

    fun loadMonth(yearMonth: YearMonth) {
        viewModelScope.launch {
            val first = yearMonth.atDay(1)
            val last = yearMonth.atEndOfMonth()
            val today = LocalDate.now()

            val prefs = db.userDao().getPrefs()
            preferredRoutineId = prefs?.preferredRoutineId
            val routine = prefs?.preferredRoutineId?.let { db.routineDao().getRoutineById(it) }

            val weekdays: Set<DayOfWeek> =
                if (routine != null)
                    routineScheduledWeekdays(
                        routine = routine,
                        isPredefined = routine.isPredefined,
                        preferredDaysCsv = prefs.preferredDaysCsv
                    )
                else emptySet()

            val routineDaysCount = if(preferredRoutineId != null){
                db.routineDao().getRoutineDaysCount(preferredRoutineId!!).coerceAtLeast(1)
            } else 1

            val weekdayOrder = weekdays.toList().sortedBy{it.value}
            val weekdayToIndex: Map<DayOfWeek, Int> = weekdayOrder.withIndex().associate {it.value to (it.index % routineDaysCount)}
            val plans = runCatching { db.planDao().getPlansBetween(first, last) }
                .getOrElse { emptyList() }
                .associateBy { it.date }

            val logs = db.workoutDao().logsBetween(first, last).associateBy { it.date }

            _days.value = buildCells(yearMonth, weekdays, weekdayToIndex, plans, logs, today)
        }
    }

    private fun buildCells(
        yearMonth: YearMonth,
        scheduledWeekdays: Set<DayOfWeek>,
        weekdayToIndex: Map<DayOfWeek, Int>,
        plans: Map<LocalDate, WorkoutPlan>,
        logs: Map<LocalDate, WorkoutLog>,
        today: LocalDate
    ): List<DayUI> {
        val firstOfMonth = yearMonth.atDay(1)
        val lastOfMonth = yearMonth.atEndOfMonth()

        fun offsetMonday(dow: DayOfWeek) = (dow.value + 6) % 7
        val leading = offsetMonday(firstOfMonth.dayOfWeek)
        val trailing = (7 - ((offsetMonday(lastOfMonth.dayOfWeek) + 1) % 7)) % 7

        val start = firstOfMonth.minusDays(leading.toLong())
        val end = lastOfMonth.plusDays(trailing.toLong())

        val out = mutableListOf<DayUI>()
        var d = start
        while (!d.isAfter(end)) {
            val inMonth = d.month == yearMonth.month
            val plan = plans[d]
            val log = logs[d]
            val baselineScheduled = inMonth && (d.dayOfWeek in scheduledWeekdays)

            val (scheduled, dayIndex) = when {
                !inMonth -> false to null
                plan != null && plan.dayIndex == WorkoutPlan.SKIP -> false to null
                plan != null && plan.dayIndex >= 0 -> true to plan.dayIndex
                baselineScheduled -> true to weekdayToIndex[d.dayOfWeek]
                else -> false to null
            }

            out.plusAssign(
                DayUI(
                    date = d,
                    inMonth = inMonth,
                    scheduled = scheduled,
                    done = (log?.done == true),
                    past = d.isBefore(today),
                    dayIndex = dayIndex
                )
            )
            d = d.plusDays(1)
        }
        return out
    }

    companion object {
        fun factory(context: Context): ViewModelProvider.Factory =
            object : ViewModelProvider.Factory {
                @Suppress("UNCHECKED_CAST")
                override fun <T : ViewModel> create(modelClass: Class<T>): T {
                    val appContext = context.applicationContext
                    val db = AppDatabase.getInstance(appContext)
                    return CalendarViewModel(db) as T
                }
            }
    }

    // funzioni di utilità

    private fun norm(list: List<String>): List<String> =
        list.map { it.trim() }.filter { it.isNotEmpty() }

    private suspend fun resolveDayIndexForDate(date: LocalDate): Int? {
        db.planDao().planByDate(date)?.let { plan ->
            return if (plan.dayIndex >= 0) plan.dayIndex else null
        }
        val prefs = db.userDao().getPrefs()
        val routineId = prefs?.preferredRoutineId ?: return null
        val routine = db.routineDao().getRoutineById(routineId) ?: return null

        val weekdays: List<DayOfWeek> = routineScheduledWeekdays(
            routine = routine,
            isPredefined = routine.isPredefined,
            preferredDaysCsv = prefs.preferredDaysCsv
        ).toList()
        if(weekdays.isEmpty()) return null
        val routineDaysCount = db.routineDao().getRoutineDaysCount(routineId).coerceAtLeast(1)

        val weekdayOrder = weekdays.sortedBy{it.value}
        val map = weekdayOrder.withIndex().associate { it.value to (it.index % routineDaysCount) }
        return map[date.dayOfWeek]
    }

    // stato "spostamento"

    var pendingMoveFrom: LocalDate? = null
        private set
    var pendingMoveGroups: List<String>? = null

    fun startMove(from: LocalDate) {
        pendingMoveFrom = from
        pendingMoveGroups = null
    }

    fun startMoveGroups(from: LocalDate, groups: List<String>) {
        pendingMoveFrom = from
        pendingMoveGroups = groups
    }

    fun cancelMove() {
        pendingMoveFrom = null
        pendingMoveGroups = null
    }

    //  spostamenti

    fun moveWorkout(to: LocalDate) {
        val from = pendingMoveFrom ?: return

        viewModelScope.launch {
            db.withTransaction {
                val originDayIndex = resolveDayIndexForDate(from) ?: return@withTransaction
                val prefs = db.userDao().getPrefs() ?: return@withTransaction
                val routineId = prefs.preferredRoutineId ?: return@withTransaction

                val moved = pendingMoveGroups?.let { norm(it) }

                if (moved == null) {
                    //  SPOSTAMENTO TOTALE

                    val destDayIndex = resolveDayIndexForDate(to)
                    if (destDayIndex == null) {
                        db.planDao().upsert(
                            WorkoutPlan(
                                date = from,
                                dayIndex = WorkoutPlan.SKIP,
                                routineId = routineId,
                                groups = ""               // "" => SKIP
                            )
                        )

                        db.planDao().upsert(
                            WorkoutPlan(
                                date = to,
                                dayIndex = originDayIndex,
                                routineId = routineId,
                                groups = null             // null => tutti i gruppi
                            )
                        )
                    } else {
                        db.planDao().upsert(
                            WorkoutPlan(
                                date = from,
                                dayIndex = destDayIndex,
                                routineId = routineId,
                                groups = null
                            )
                        )
                        db.planDao().upsert(
                            WorkoutPlan(
                                date = to,
                                dayIndex = originDayIndex,
                                routineId = routineId,
                                groups = null
                            )
                        )
                    }
                } else {
                    //  SPOSTAMENTO PARZIALE (GRUPPI)

                    // Stato attuale della destinazione PRIMA della modifica
                    val destPlanBefore = db.planDao().planByDate(to)
                    val destEffectiveDayIndexBefore = resolveDayIndexForDate(to)

                    val (destDayIndexToUse, destGroupsList) =
                        if (destEffectiveDayIndexBefore == null ||
                            destPlanBefore?.dayIndex == WorkoutPlan.SKIP
                        ) {
                            // Caso A: giorno libero / senza allenamento vero e proprio
                            // -> la destinazione diventa un giorno con la routine dell'origine
                            originDayIndex to moved
                        } else {
                            // Caso B: la destinazione ha già un programma previsto dalla scheda
                            // -> facciamo l'UNIONE dei gruppi esistenti + quelli spostati

                            // gruppi "effettivi" attuali del giorno di destinazione
                            val baseDestGroups = norm(groupsForDay(to)) // usa stato prima dell'update

                            val union = (baseDestGroups + moved)
                                .distinctBy { it.lowercase() }

                            destEffectiveDayIndexBefore to union
                        }

                    // 1) destinazione: salva i gruppi uniti
                    db.planDao().upsert(
                        WorkoutPlan(
                            date = to,
                            dayIndex = destDayIndexToUse,
                            routineId = routineId,
                            groups = destGroupsList.joinToString(",")
                        )
                    )

                    // 2) origine: gruppi rimanenti (baseline - moved)
                    val baselineOrigin = norm(groupsForDay(from))
                    val remaining = baselineOrigin.filterNot { b ->
                        moved.any { it.equals(b, ignoreCase = true) }
                    }

                    if (remaining.isEmpty()) {
                        // nessun gruppo rimasto → origine libera
                        db.planDao().upsert(
                            WorkoutPlan(
                                date = from,
                                dayIndex = WorkoutPlan.SKIP,
                                routineId = routineId,
                                groups = ""
                            )
                        )
                    } else {
                        db.planDao().upsert(
                            WorkoutPlan(
                                date = from,
                                dayIndex = originDayIndex,
                                routineId = routineId,
                                groups = remaining.joinToString(",")
                            )
                        )
                    }
                }
            }

            // reset stato "pick mode"
            pendingMoveFrom = null
            pendingMoveGroups = null
            reload()
        }
    }

    suspend fun checkAndMarkDayDone(date: LocalDate): Boolean {
        val prefs = db.userDao().getPrefs() ?: return false
        val routineId = prefs.preferredRoutineId ?: return false
        val dayIndex = resolveDayIndexForDate(date) ?: return false

        val previousLog = db.workoutDao().getByDate(date)
        val wasDone = (previousLog?.done == true)

        // quante ne prevede la scheda (no Extra)
        val planned = db.planDao().plannedExerciseCount(
            routineId = routineId,
            dayIndex = dayIndex,
            extraGroup = "Extra",
            allowedGroups = groupsForDay(date)

        )

        if (planned <= 0) {
            // niente da fare per quel giorno
            db.workoutDao().delete(date)
            reload()
            return false
        }

        // quante sono state completate (no Extra)
        val completed = db.exerciseSessionDao().completedExerciseCount(
            date = date,
            extraGroup = "Extra",
            allowedGroups = groupsForDay(date)
        )

        val isDone = completed >= planned

        if (isDone) {
            // segna come completato (o aggiorna)
            db.workoutDao().insert(
                WorkoutLog(
                    date = date,
                    routineId = routineId,
                    done = true,
                    dayIndex = dayIndex,
                    completedAt = System.currentTimeMillis()
                )
            )
        } else {
            // non ancora completato → togli l’eventuale spunta
            db.workoutDao().delete(date)
        }

        reload()
        return (!wasDone && isDone)
    }



    //  gruppi del giorno

    suspend fun groupsForDay(date: LocalDate): List<String> {
        db.planDao().planByDate(date)?.groups?.let { g ->
            val list = norm(g.split(','))
            if (list.isNotEmpty()) return list             // plan parziale
            // stringa vuota => SKIP: non ritorno qui, vado al baseline
        }

        val prefs = db.userDao().getPrefs() ?: return MuscleGroups.ALL
        val routineId = prefs.preferredRoutineId ?: return MuscleGroups.ALL
        val dayIndex = resolveDayIndexForDate(date) ?: return MuscleGroups.ALL

        val groups = db.routineDao().distinctGroupsForDay(routineId, dayIndex)
        return if (groups.isNotEmpty()) groups else MuscleGroups.ALL
    }

    suspend fun completedGroups(date: LocalDate): List<String> {
        return db.exerciseSessionDao().completedGroupsForDate(date)
    }
}