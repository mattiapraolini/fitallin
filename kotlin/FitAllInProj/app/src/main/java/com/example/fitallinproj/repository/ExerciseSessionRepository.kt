package com.example.fitallinproj.repository

import android.content.SharedPreferences
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.ExerciseSetLog
import com.example.fitallinproj.entity.ExerciseSession
import java.time.LocalDate

class ExerciseSessionRepository(
    private val db: AppDatabase,
    private val prefs: SharedPreferences
) {

    private fun key(sid: Long, k: String) = "sid_${sid}_$k"

    enum class Phase { IDLE, WORKING, RECOVERY, PAUSED, COMPLETED }

    data class PersistedPhase(
        val phase: Phase,
        val workStartRt: Long? = null,
        val recoveryStartRt: Long? = null,
        val recoveryTotalMs: Long? = null,
        val currentSet: Int? = null,
        val workElapsedMs: Long? = null
    )

    suspend fun ensureSession(
        dateEpoch: Long,
        exerciseId: Int,
        recoverySeconds: Int,
        isExtra: Boolean
    ): ExerciseSession {

        val date = LocalDate.ofEpochDay(dateEpoch)
        val dao = db.exerciseSessionDao()

        //  Comportamento classico (esercizi da palestra)
        if (!isExtra) {
            val existing = dao.getLastSession(
                date = date,
                exerciseId = exerciseId,
                routineId = null,
                dayIndex = null
            )
            if (existing != null) return existing
            return createNewSession(date, exerciseId, recoverySeconds)
        }

        // EXTRA: multi-sessione
        // prendo tutte le sessioni dell’esercizio in quel giorno
        val allToday: List<ExerciseSession> = dao.getSessionsForDate(date, exerciseId)
        val today = LocalDate.now()

        return if(date.isBefore(today)) {
            // se ce n’è una NON completata -> la riprendo
            // blocco per giorni passati
            val unfinished = allToday.firstOrNull { !it.completed }
            if (unfinished != null) return unfinished
            val last = allToday.lastOrNull()
            if (last != null) return last

            // tutte completate -> nuova sessione
            createNewSession(date, exerciseId, recoverySeconds)

        } else {
            //Logica classica
            val unfinished = allToday.firstOrNull { !it.completed }
            if (unfinished != null) return unfinished

            createNewSession(date, exerciseId, recoverySeconds)
        }
    }

    // CREAZIONE SESSIONE (identica al vecchio comportamento)
    private suspend fun createNewSession(
        date: LocalDate,
        exerciseId: Int,
        recoverySeconds: Int
    ): ExerciseSession {
        val id = db.exerciseSessionDao().insert(
            ExerciseSession(
                date = date,
                exerciseId = exerciseId,
                routineId = null,
                dayIndex = null,
                totalSets = 0,
                totalReps = 0,
                recoverySec = recoverySeconds,
                startedAt = System.currentTimeMillis(),
                finishedAt = null,
                totalWorkMs = 0L,
                totalRecoveryMs = 0L,
                completed = false,
                steps = 0,
                distanceKm = 0f
            )
        )
        return db.exerciseSessionDao().getSessionById(id)!!
    }

    suspend fun getSessionById(id: Long) = db.exerciseSessionDao().getSessionById(id)

    // LOG SET
    suspend fun logWorkSet(sessionId: Long, setIndex: Int, workMs: Long): Long {
        val setId = db.exerciseSetLogDao().insert(
            ExerciseSetLog(
                sessionId = sessionId,
                workMs = workMs,
                setIndex = setIndex,
                recoveryMs = 0L
            )
        )
        db.exerciseSessionDao().addWorkAndRecovery(sessionId, workMs, 0L)
        db.exerciseSessionDao().updateTotalSets(sessionId, setIndex)
        return setId
    }

    suspend fun setRecoveryForSet(setId: Long, sessionId: Long, recoveryMs: Long) {
        if (setId != 0L) {
            db.exerciseSetLogDao().updateRecoveryMs(setId, recoveryMs)
        }
        db.exerciseSessionDao().addWorkAndRecovery(sessionId, 0L, recoveryMs)
    }

    // COMPLETAMENTO SESSIONE (identico al vecchio: non tocco totalWorkMs/totalRecoveryMs)
    suspend fun markSessionCompleted(sessionId: Long, totalReps: Int) {
        val current = db.exerciseSessionDao().getSessionById(sessionId) ?: return

        db.exerciseSessionDao().update(
            current.copy(
                totalReps = totalReps,
                completed = true,
                finishedAt = System.currentTimeMillis()
            )
        )
    }

    // PASSI / DISTANZA
    suspend fun updateStepsDistance(sessionId: Long, steps: Int, distanceKm: Float) {
        db.exerciseSessionDao().updateStepsAndDistance(sessionId, steps, distanceKm)
    }

    fun loadStepsDistanceFallback(session: ExerciseSession): Pair<Int, Float> {
        val steps = (session.steps ?: 0)
            .takeIf { it >= 0 }
            ?: prefs.getInt(key(session.id, "steps"), 0)

        val dist = (session.distanceKm ?: 0f)
            .takeIf { it >= 0f }
            ?: prefs.getFloat(key(session.id, "distanceKm"), 0f)

        return steps to dist
    }

    // PERSISTENZA FORTE PER RIPRISTINO
    fun savePhaseWorking(sessionId: Long, workStartRt: Long, currentSet: Int) {
        prefs.edit()
            .putString(key(sessionId, "phase"), Phase.WORKING.name)
            .putLong(key(sessionId, "workStartRt"), workStartRt)
            .putInt(key(sessionId, "currentSet"), currentSet)
            .apply()
    }

    fun savePhaseRecovery(
        sessionId: Long,
        recoveryStartRt: Long,
        recoveryTotalMs: Long,
        currentSet: Int
    ) {
        prefs.edit()
            .putString(key(sessionId, "phase"), Phase.RECOVERY.name)
            .putLong(key(sessionId, "recoveryStartRt"), recoveryStartRt)
            .putLong(key(sessionId, "recoveryTotalMs"), recoveryTotalMs)
            .putInt(key(sessionId, "currentSet"), currentSet)
            .apply()
    }

    fun savePhasePaused(sessionId: Long, elapsedMs: Long, currentSet: Int) {
        prefs.edit()
            .putString(key(sessionId, "phase"), Phase.PAUSED.name)
            .putLong(key(sessionId, "workElapsedMs"), elapsedMs)
            .putInt(key(sessionId, "currentSet"), currentSet)
            .apply()
    }

    fun clearPrefs(sessionId: Long) {
        prefs.edit()
            .remove(key(sessionId, "phase"))
            .remove(key(sessionId, "workStartRt"))
            .remove(key(sessionId, "recoveryStartRt"))
            .remove(key(sessionId, "recoveryTotalMs"))
            .remove(key(sessionId, "currentSet"))
            .remove(key(sessionId, "steps"))
            .remove(key(sessionId, "distanceKm"))
            .remove(key(sessionId, "workElapsedMs"))
            .apply()
    }

    fun saveStepsToPrefs(sessionId: Long, steps: Int, distanceKm: Float) {
        prefs.edit()
            .putInt(key(sessionId, "steps"), steps)
            .putFloat(key(sessionId, "distanceKm"), distanceKm)
            .apply()
    }

    fun loadPersistedPhase(sessionId: Long): PersistedPhase? {
        val pStr = prefs.getString(key(sessionId, "phase"), null) ?: return null
        val phase = try {
            Phase.valueOf(pStr)
        } catch (_: Exception) {
            return null
        }
        val curSet = prefs.getInt(key(sessionId, "currentSet"), 1)

        return when (phase) {
            Phase.WORKING ->
                PersistedPhase(
                    phase = Phase.WORKING,
                    workStartRt = prefs.getLong(key(sessionId, "workStartRt"), 0L),
                    currentSet = curSet
                )

            Phase.RECOVERY ->
                PersistedPhase(
                    phase = Phase.RECOVERY,
                    recoveryStartRt = prefs.getLong(key(sessionId, "recoveryStartRt"), 0L),
                    recoveryTotalMs = prefs.getLong(key(sessionId, "recoveryTotalMs"), 0L),
                    currentSet = curSet
                )

            Phase.PAUSED ->
                PersistedPhase(
                    phase = Phase.PAUSED,
                    workElapsedMs = prefs.getLong(key(sessionId, "workElapsedMs"), 0L),
                    currentSet = curSet
                )

            else -> PersistedPhase(phase)
        }
    }
}