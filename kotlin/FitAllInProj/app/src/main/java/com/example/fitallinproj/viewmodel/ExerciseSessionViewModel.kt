package com.example.fitallinproj.viewmodel

import androidx.lifecycle.SavedStateHandle
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.example.fitallinproj.helpers.StepCounter
import com.example.fitallinproj.manager.ExerciseTimerManager
import com.example.fitallinproj.manager.StepTracker
import com.example.fitallinproj.repository.ExerciseSessionRepository
import com.example.fitallinproj.repository.RecordRepository
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

class ExerciseSessionViewModel(
    private val repo: ExerciseSessionRepository,
    private val recordRepo: RecordRepository,
    private val savedState: SavedStateHandle,
    private val args: VMArgs,
) : ViewModel() {

    data class VMArgs(
        val dateEpoch: Long,
        val exerciseId: Int,
        val totalSets: Int,
        val totalReps: Int,
        val recoverySeconds: Int,
        val fromCalendar: Boolean,
        val isStepBased: Boolean = false,
        val gender: String? = null,
        val isExtra: Boolean = false
    )

    enum class Phase { IDLE, WORKING, RECOVERY, PAUSED, COMPLETED }

    data class UiState(
        val sessionId: Long = 0L,
        val exerciseId: Int = 0,
        val phase: Phase = Phase.IDLE,
        val currentSet: Int = 1,
        val totalSets: Int = 1,
        val workElapsedMsCurrent: Long = 0L,
        val recoveryRemainingMs: Long = 0L,
        val totalWorkMs: Long = 0L,
        val totalRecoveryMs: Long = 0L,
        val steps: Int = 0,
        val distanceKm: Float = 0f
    )

    sealed interface Event { object Completed : Event }

    private val timer = ExerciseTimerManager()
    private var lastSetLogId: Long = 0L

    private val _state =
        MutableStateFlow(UiState(totalSets = args.totalSets.coerceAtLeast(1)))
    val state = _state.asStateFlow()

    private val _events = MutableSharedFlow<Event>()
    val events = _events.asSharedFlow()

    // Step counter
    private var stepTracker: StepTracker? = null
    private val isStepBased = args.isStepBased
    private val isExtra = args.isExtra

    private var stepLengthMeters : Float = strideFromGender(args.gender)

    init {
        viewModelScope.launch(Dispatchers.IO) {
            val session = repo.ensureSession(
                dateEpoch = args.dateEpoch,
                exerciseId = args.exerciseId,
                recoverySeconds = args.recoverySeconds,
                isExtra = args.isExtra
            )
            val dbSession = repo.getSessionById(session.id)!!
            val completedSets = dbSession.totalSets.toInt().coerceAtLeast(0)

            stepLengthMeters = computeStrideFromLastHeight(args.gender)

            val (savedSteps, savedDist) = repo.loadStepsDistanceFallback(dbSession)

            if (dbSession.completed) {
                _state.value = _state.value.copy(
                    sessionId = dbSession.id,
                    exerciseId = args.exerciseId,
                    phase = Phase.COMPLETED,
                    currentSet = args.totalSets,
                    totalSets = args.totalSets,
                    totalWorkMs = dbSession.totalWorkMs,
                    totalRecoveryMs = dbSession.totalRecoveryMs,
                    steps = savedSteps,
                    distanceKm = savedDist
                )
                repo.clearPrefs(dbSession.id)
            } else {
                _state.value = _state.value.copy(
                    sessionId = dbSession.id,
                    exerciseId = args.exerciseId,
                    phase = Phase.IDLE,
                    currentSet = (completedSets + 1).coerceAtMost(args.totalSets),
                    totalSets = args.totalSets,
                    totalWorkMs = dbSession.totalWorkMs,
                    totalRecoveryMs = dbSession.totalRecoveryMs,
                    steps = savedSteps,
                    distanceKm = savedDist
                )

                restoreFromPrefsIfAny(dbSession.id)
            }
        }
    }

    //  Intent API (UI -> VM)

    fun startWork() {
        if (_state.value.phase != Phase.IDLE && _state.value.phase != Phase.PAUSED) return

        val alreadyMs =
            if (_state.value.phase == Phase.PAUSED) _state.value.workElapsedMsCurrent else 0L
        val startRt = timer.startWorkNow(alreadyMs)

        _state.value = _state.value.copy(phase = Phase.WORKING)
        saveForRestore()
        repo.savePhaseWorking(state.value.sessionId, startRt, state.value.currentSet)

        if (isStepBased) {
            stepTracker?.start(initialSteps = state.value.steps, onUpdate = ::onStepsUpdated)
        }

        viewModelScope.launch {
            while (state.value.phase == Phase.WORKING) {
                _state.value = _state.value.copy(workElapsedMsCurrent = timer.workElapsed())
                repo.savePhaseWorking(state.value.sessionId, startRt, state.value.currentSet)
                delay(1000)
            }
        }
    }

    fun stopWorkStartRecovery() {
        if (_state.value.phase != Phase.WORKING) return

        val thisSetMs = timer.workElapsed().coerceAtLeast(0L)

        if (isStepBased) stepTracker?.stop()

        viewModelScope.launch(Dispatchers.IO) {
            lastSetLogId = repo.logWorkSet(
                sessionId = state.value.sessionId,
                setIndex = state.value.currentSet,
                workMs = thisSetMs
            )
        }

        val (recStart, totalMs) = timer.startRecovery(args.recoverySeconds * 1000L)
        _state.value = _state.value.copy(
            phase = Phase.RECOVERY,
            workElapsedMsCurrent = thisSetMs,
            totalWorkMs = state.value.totalWorkMs + thisSetMs,
            recoveryRemainingMs = totalMs
        )
        saveForRestore()

        repo.savePhaseRecovery(
            state.value.sessionId,
            recStart,
            totalMs,
            state.value.currentSet
        )

        viewModelScope.launch {
            while (state.value.phase == Phase.RECOVERY) {
                val remaining = timer.recoveryRemaining().coerceAtLeast(0L)
                _state.value = _state.value.copy(recoveryRemainingMs = remaining)
                repo.savePhaseRecovery(
                    state.value.sessionId,
                    recStart,
                    totalMs,
                    state.value.currentSet
                )
                if (remaining == 0L) {
                    completeRecovery(totalMs)
                    break
                }
                delay(1000)
            }
        }
    }

    fun skipRecovery() {
        if (_state.value.phase != Phase.RECOVERY) return
        val elapsed = timer.recoveryElapsed()
        completeRecovery(elapsed)
    }

    fun pauseWork() {
        // la pausa ha senso solo per le EXTRA
        if (!isExtra) return
        if (_state.value.phase != Phase.WORKING) return

        val elapsed = timer.pauseWork()
        if (isStepBased) stepTracker?.pause(_state.value.steps)

        _state.value = _state.value.copy(
            phase = Phase.PAUSED,
            workElapsedMsCurrent = elapsed
        )
        saveForRestore()

        viewModelScope.launch(Dispatchers.IO) {
            repo.savePhasePaused(
                sessionId = state.value.sessionId,
                elapsedMs = elapsed,
                currentSet = state.value.currentSet
            )
        }
    }

    fun finishExercise() {
        if (state.value.phase == Phase.COMPLETED) return

        // Ferma il contatore passi se attivo
        if (isStepBased) {
            stepTracker?.stop()
        }

        // Marca la sessione come completata nel DB
        viewModelScope.launch(Dispatchers.IO) {
            repo.markSessionCompleted(
                sessionId = state.value.sessionId,
                totalReps = args.totalReps
            )
        }

        // Aggiorna lo stato UI
        _state.value = _state.value.copy(
            phase = Phase.COMPLETED,
            currentSet = args.totalSets
        )

        clearSavedState()
        repo.clearPrefs(state.value.sessionId)

        viewModelScope.launch {
            _events.emit(Event.Completed)
        }
    }

    //  Internals

    private fun completeRecovery(elapsedMs: Long) {
        val safe = elapsedMs.coerceAtLeast(0L)

        viewModelScope.launch(Dispatchers.IO) {
            repo.setRecoveryForSet(lastSetLogId, state.value.sessionId, safe)
        }

        val next = state.value.currentSet + 1
        val newTotalRec = state.value.totalRecoveryMs + safe

        if (next > args.totalSets) {
            if (isStepBased) stepTracker?.stop()

            _state.value = _state.value.copy(
                phase = Phase.COMPLETED,
                currentSet = args.totalSets,
                recoveryRemainingMs = 0L,
                totalRecoveryMs = newTotalRec
            )

            clearSavedState()
            repo.clearPrefs(state.value.sessionId)

            viewModelScope.launch(Dispatchers.IO) {
                repo.markSessionCompleted(
                    sessionId = state.value.sessionId,
                    totalReps = args.totalReps
                )
            }
            viewModelScope.launch { _events.emit(Event.Completed) }
        } else {
            _state.value = _state.value.copy(
                phase = Phase.IDLE,
                currentSet = next,
                workElapsedMsCurrent = 0L,
                recoveryRemainingMs = 0L,
                totalRecoveryMs = newTotalRec
            )

            clearSavedState()
            repo.clearPrefs(state.value.sessionId)
        }
    }

    //  Persistenza leggera (SavedState) + forte (Prefs)

    private fun saveForRestore() {
        savedState["phase"] = _state.value.phase.name
        savedState["sessionId"] = _state.value.sessionId
        savedState["currentSet"] = _state.value.currentSet
        savedState["totalSets"] = _state.value.totalSets
    }

    private fun clearSavedState() {
        savedState["phase"] = null
        savedState["sessionId"] = null
        savedState["currentSet"] = null
        savedState["totalSets"] = null
    }

    private fun restoreFromPrefsIfAny(sessionId: Long) {
        when (val persisted = repo.loadPersistedPhase(sessionId)) {
            null -> return
            else -> when (persisted.phase) {
                ExerciseSessionRepository.Phase.WORKING -> {
                    val curSet = persisted.currentSet ?: state.value.currentSet
                    val startRt = persisted.workStartRt ?: return
                    timer.restoreWork(startRt)
                    _state.value = _state.value.copy(
                        phase = Phase.WORKING,
                        currentSet = curSet,
                        workElapsedMsCurrent = timer.workElapsed()
                    )
                    if (isStepBased) {
                        stepTracker?.start(
                            initialSteps = state.value.steps,
                            onUpdate = ::onStepsUpdated
                        )
                    }

                    viewModelScope.launch {
                        while (state.value.phase == Phase.WORKING) {
                            _state.value = _state.value.copy(
                                workElapsedMsCurrent = timer.workElapsed()
                            )
                            delay(1000)
                        }
                    }
                }

                ExerciseSessionRepository.Phase.RECOVERY -> {
                    val curSet = persisted.currentSet ?: state.value.currentSet
                    val recTotal =
                        persisted.recoveryTotalMs ?: (args.recoverySeconds * 1000L)
                    val recStart = persisted.recoveryStartRt ?: return
                    timer.restoreRecovery(recStart, recTotal)
                    _state.value = _state.value.copy(
                        phase = Phase.RECOVERY,
                        currentSet = curSet,
                        recoveryRemainingMs = timer.recoveryRemaining()
                    )

                    viewModelScope.launch {
                        while (state.value.phase == Phase.RECOVERY) {
                            val rem = timer.recoveryRemaining()
                            _state.value = _state.value.copy(recoveryRemainingMs = rem)

                            if (rem == 0L) {
                                completeRecovery(recTotal)
                                break
                            }
                            delay(1000)
                        }
                    }
                }
                ExerciseSessionRepository.Phase.PAUSED -> {
                    val curSet = persisted.currentSet ?: state.value.currentSet
                    val elapsed = persisted.workElapsedMs ?: 0

                    _state.value = _state.value.copy(
                        phase = Phase.PAUSED,
                        currentSet = curSet,
                        workElapsedMsCurrent = elapsed
                    )

                }

                else -> Unit
            }
        }
    }

    // Collegamento dallo UI al contatore passi
    fun bindStepCounter(counter: StepCounter?) {
        if (!isStepBased) return
        if (counter == null) {
            stepTracker?.stop()
            stepTracker = null
            return
        }
        stepTracker = StepTracker(counter, stepLengthMeters)
        if (state.value.phase == Phase.WORKING) {
            stepTracker?.start(initialSteps = state.value.steps, onUpdate = ::onStepsUpdated)
        }
    }

    private fun onStepsUpdated(steps: Int, distanceKm: Float) {
        if (!isStepBased) return
        _state.value = _state.value.copy(steps = steps, distanceKm = distanceKm)
        repo.saveStepsToPrefs(state.value.sessionId, steps, distanceKm)
        viewModelScope.launch(Dispatchers.IO) {
            repo.updateStepsDistance(state.value.sessionId, steps, distanceKm)
        }
    }

    private fun strideFromGender(gender: String?): Float {
        val g = gender?.lowercase() ?: ""
        return when {
            g.contains("female") || g.contains("femmina") || g.contains("donna") -> 0.72f
            g.contains("male") || g.contains("maschio") || g.contains("uomo") -> 0.80f
            else -> 0.76f
        }
    }

    private suspend fun computeStrideFromLastHeight(gender: String?): Float {
        val defaultStride = strideFromGender(gender)
        val lastHeight = recordRepo.getLatestBiometric()?.height

        if (lastHeight == null || lastHeight <= 0f) {
            return defaultStride
        }

        val heightMeters = lastHeight / 100f

        val g = gender?.lowercase() ?: ""
        val isFemale = g.contains("female") || g.contains("femmina") || g.contains("donna")
        val isMale = g.contains("male") || g.contains("maschio") || g.contains("uomo")

        return when {
            isFemale -> heightMeters * 0.413f
            isMale -> heightMeters * 0.415f
            else -> heightMeters * 0.414f
        }
    }

    // funzione di formato
    fun formatMs(ms: Long): String {
        val s = ms / 1000
        val m = s / 60
        val sec = s % 60
        return "%02d:%02d".format(m, sec)
    }

    override fun onCleared() {
        super.onCleared()
        stepTracker?.stop()
    }
}