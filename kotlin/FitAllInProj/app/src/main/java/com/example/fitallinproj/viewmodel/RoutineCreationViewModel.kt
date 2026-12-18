package com.example.fitallinproj.viewmodel

import android.content.Context
import android.os.Build
import androidx.annotation.RequiresApi
import androidx.lifecycle.ViewModel
import androidx.room.withTransaction
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.model.RoutineWithXrefs
import com.example.fitallinproj.model.XrefWithExercise
import com.example.fitallinproj.entity.Routine
import com.example.fitallinproj.entity.RoutineExerciseCrossRef
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlin.collections.any
import kotlin.collections.forEach
import kotlin.collections.forEachIndexed
import kotlin.collections.getOrPut
import kotlin.collections.isNotEmpty
import kotlin.collections.joinToString
import kotlin.collections.lastIndex
import kotlin.collections.map
import kotlin.collections.maxOfOrNull
import kotlin.collections.orEmpty
import kotlin.collections.plusAssign
import kotlin.collections.sortedBy
import kotlin.collections.sortedWith
import kotlin.collections.withIndex
import kotlin.comparisons.thenBy
import kotlin.takeIf
import kotlin.text.isBlank
import kotlin.text.isNotBlank
import kotlin.text.split
import kotlin.text.trim
import kotlin.toString

class RoutineCreationViewModel: ViewModel() {
    var editRoutineId: Int? = null
    var routineName: String = ""
    val selectedDays = mutableListOf<String>()
    val schedaPerGiorno =
        mutableListOf<LinkedHashMap<String, MutableList<RoutineExerciseCrossRef>>>()


    fun reset() {
        editRoutineId = null
        routineName = ""
        selectedDays.clear()
        schedaPerGiorno.clear()
    }


    fun preparaScheda() {
        if (schedaPerGiorno.isEmpty()) {
            repeat(selectedDays.size) {
                schedaPerGiorno.add(LinkedHashMap())
            }
        }
    }

    fun startData(from: RoutineWithXrefs) {
        // 1) campi base
        editRoutineId = from.routine.id
        routineName   = from.routine.name ?: ""

        // 2) giorni (etichette)
        selectedDays.clear()
        val dayLabels = from.routine.days?.split(",")?.map { it.trim() }.orEmpty()
        selectedDays.addAll(dayLabels)

        // 3) calcola quanti "contenitori giorno" servono davvero
        val maxDayIdxInData = from.xrefs.maxOfOrNull { it.xref.dayIndex } ?: -1
        val sizeNeeded = kotlin.comparisons.maxOf(dayLabels.size, maxDayIdxInData + 1, 1)

        schedaPerGiorno.clear()
        repeat(sizeNeeded) { schedaPerGiorno.add(LinkedHashMap()) }

        // 4) ricostruisci gruppi+esercizi giorno per giorno (senza uscire dai limiti)
        from.xrefs
            .sortedWith(
                compareBy<XrefWithExercise>({ it.xref.dayIndex })
                    .thenBy { it.xref.order }
                    .thenBy { it.xref.id }
            )
            .forEach { row ->
                val day = row.xref.dayIndex
                val group  = row.exercise.muscleGroup
                val bucket = schedaPerGiorno[day].getOrPut(group) { mutableListOf() }

                bucket.plusAssign(
                    RoutineExerciseCrossRef(
                        id = row.xref.id,
                        routineId = row.xref.routineId,
                        exerciseId = row.xref.exerciseId,
                        order = row.xref.order,
                        sets = row.xref.sets,
                        reps = row.xref.reps,
                        dayIndex = row.xref.dayIndex
                    )
                )
            }
    }

    private fun daysCsv(): String = selectedDays.joinToString(",") { it.trim() }

    fun isSchedaValida(): Boolean {
        if (routineName.isBlank()) return false
        if (selectedDays.isEmpty()) return false
        if (schedaPerGiorno.size != selectedDays.size) return false
        for (giorno in schedaPerGiorno) {
            if (giorno.isEmpty()) return false
            if (giorno.values.any { it.isEmpty() }) return false
        }
        return true
    }

    suspend fun salvaScheda(ctx: Context): Int = withContext(Dispatchers.IO) {
        val db = AppDatabase.Companion.getInstance(ctx)
        val dao = db.routineDao()

        var outId = editRoutineId ?: 0

        db.withTransaction {
            // 1) Routine
            if (editRoutineId == null) {
                val idLong = dao.insertRoutine(
                    Routine(
                        id = 0,
                        name = routineName.takeIf { it.isNotBlank() }
                            .toString(),
                        isPredefined = false,
                        days = daysCsv()))
                outId = idLong.toInt()
            } else {
                val curr = dao.getRoutineById(outId) ?: return@withTransaction
                dao.updateRoutine(
                    curr.copy(
                        name = routineName.takeIf { it.isNotBlank() }.toString() ?: curr.name,
                        days = daysCsv()
                    )
                )
                dao.deleteXrefsForRoutine(outId)

            }
            // 2) Righe esercizi
            val rows = mutableListOf<RoutineExerciseCrossRef>()

            // schedaPerGiorno: Map<Int, Map<String, MutableList<RoutineExerciseCrossRef>>>
            schedaPerGiorno.withIndex().forEach { (dayIdx, groups) ->
                groups.values.forEach { list ->
                    list.sortedBy { it.order }.forEachIndexed { idx, x ->
                        // ordina e ricrea le righe con l’ID corretto
                        rows.plusAssign(
                            RoutineExerciseCrossRef(
                                id = 0L,
                                routineId = outId,
                                exerciseId = x.exerciseId,
                                order = idx + 1,
                                sets = x.sets,
                                reps = x.reps,
                                dayIndex = dayIdx
                            )
                        )
                    }
                }
            }
            if (rows.isNotEmpty())
                dao.insertRoutineExercises(rows)
        }
        outId
    }

    // Mantieni i gruppi/esercizi già caricati, limita solo la dimensione
    @RequiresApi(Build.VERSION_CODES.VANILLA_ICE_CREAM)
    fun ensureSizeMatchesDays() {
        val wanted = selectedDays.size
       while(schedaPerGiorno.size < wanted){
           schedaPerGiorno.add(LinkedHashMap())
       }
        while(schedaPerGiorno.size > wanted){
            schedaPerGiorno.removeAt(schedaPerGiorno.lastIndex)
        }
    }
}