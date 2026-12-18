package com.example.fitallinproj.fragments.workout

import android.annotation.SuppressLint
import android.content.Context
import android.os.Bundle
import android.os.SystemClock
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Chronometer
import android.widget.ImageView
import android.widget.TextView
import android.widget.Toast
import androidx.core.view.isVisible
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import com.bumptech.glide.Glide
import com.example.fitallinproj.R
import com.example.fitallinproj.helpers.PermissionHelper
import com.example.fitallinproj.helpers.StepCounter
import com.example.fitallinproj.util.formatDuration
import com.example.fitallinproj.viewmodel.ExerciseSessionViewModel
import com.example.fitallinproj.viewmodel.ExerciseSessionViewModel.Phase
import com.example.fitallinproj.viewmodel.ExerciseSessionViewModel.VMArgs
import com.example.fitallinproj.viewmodel.ExerciseSessionViewModelFactory
import com.google.android.material.appbar.MaterialToolbar
import com.google.android.material.bottomsheet.BottomSheetDialogFragment
import com.google.android.material.button.MaterialButton
import kotlinx.coroutines.launch
import java.time.LocalDate

class ExerciseDetailsBottomSheet : BottomSheetDialogFragment() {

    // args UI
    private var name: String = ""
    private var gifUri: String = ""
    private var description: String = ""
    private var muscleGroup: String = ""
    private var isUserCreated: Boolean = false
    private var isExtra: Boolean = false
    private var isToday: Boolean = true
    private var isPast: Boolean = false
    private var isFuture: Boolean = false
    private var showEditDelete: Boolean = true


    // args sessione
    private var fromCalendar: Boolean = false
    private var dateEpoch: Long = 0L
    private var totalSets: Int = 1
    private var totalReps: Int = 0
    private var recoverySeconds: Int = 90
    private var exerciseId: Int = 0
    private var trackSteps: Boolean = false
    private var stepCounter: StepCounter? = null

    // VM
    private lateinit var vm: ExerciseSessionViewModel

    //  UI
    private lateinit var timerGroup: View
    private lateinit var workChrono: Chronometer
    private lateinit var btnPrimaryTimer: MaterialButton
    private lateinit var recoveryLabel: TextView
    private lateinit var btnSkipRecovery: MaterialButton
    private lateinit var btnCompleted: MaterialButton
    private lateinit var timerSetLabel: TextView
    private lateinit var btnPauseResume: MaterialButton
    private lateinit var recoveryRow: View
    private lateinit var tvRecovery: TextView

    companion object {
        const val RESULT_EXERCISE_COMPLETED = "exercise_session_completed"

        fun newIstance(
            exerciseId: Int,
            name: String,
            gifUri: String,
            description: String,
            muscleGroup: String,
            isUserCreated: Boolean,
            restSeconds: Int,
            isExtra: Boolean = false,
            showEditDelete: Boolean = true
        ) = ExerciseDetailsBottomSheet().apply {
            arguments = Bundle().apply {
                putString("name", name)
                putString("gifUri", gifUri)
                putString("description", description)
                putString("muscleGroup", muscleGroup)
                putBoolean("fromCalendar", false)
                putBoolean("isUserCreated", isUserCreated)
                putBoolean("isExtra", isExtra)
                putLong("dateEpoch", 0L)
                putInt("totalSets", 1)
                putInt("recoverySeconds", restSeconds)
                putInt("exerciseId", exerciseId)
                putBoolean("showEditDelete", showEditDelete)
            }
        }

        fun newFromCalendar(
            name: String,
            gifUri: String,
            description: String,
            muscleGroup: String,
            dateEpoch: Long,
            totalSets: Int,
            totalReps: Int,
            recoverySeconds: Int,
            exerciseId: Int,
            isExtra: Boolean = false
        ) = ExerciseDetailsBottomSheet().apply {
            arguments = Bundle().apply {
                putString("name", name)
                putString("gifUri", gifUri)
                putString("description", description)
                putString("muscleGroup", muscleGroup)
                putBoolean("fromCalendar", true)
                putBoolean("isExtra", isExtra)
                putLong("dateEpoch", dateEpoch)
                putInt("totalSets", totalSets)
                putInt("totalReps", totalReps)
                putInt("recoverySeconds", recoverySeconds)
                putInt("exerciseId", exerciseId)
                putBoolean("showEditDelete", false)
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Leggi argomenti
        arguments?.let {
            name = it.getString("name") ?: ""
            gifUri = it.getString("gifUri") ?: ""
            description = it.getString("description") ?: ""
            muscleGroup = it.getString("muscleGroup") ?: ""
            isUserCreated = it.getBoolean("isUserCreated", false)
            fromCalendar = it.getBoolean("fromCalendar", false)
            isExtra = it.getBoolean("isExtra", false)
            dateEpoch = it.getLong("dateEpoch", 0L)
            totalSets = it.getInt("totalSets", 1).coerceAtLeast(1)
            totalReps = it.getInt("totalReps", 0).coerceAtLeast(0)

            recoverySeconds = it.getInt("recoverySeconds", 90).coerceAtLeast(0)
            exerciseId = it.getInt("exerciseId", 0)

            trackSteps = name.equals("Corsa leggera", true) ||
                    name.equals("Corsa intensa", true) ||
                    name.equals("Tapis Roulant", true)

            showEditDelete = it.getBoolean("showEditDelete", true)
        }

        if (!isUserCreated && recoverySeconds <= 0) {
            recoverySeconds = 90
        }

        val prefs = requireContext().getSharedPreferences("profilePrefs", Context.MODE_PRIVATE)
        val gender = prefs.getString("gender", "Non specificato")
        val today = LocalDate.now().toEpochDay()

        if(fromCalendar && dateEpoch != 0L) {
            isToday = dateEpoch == today
            isPast = dateEpoch < today
            isFuture = dateEpoch > today
        } else {
            isToday = true
            isPast = false
            isFuture = false
        }

        val factory = ExerciseSessionViewModelFactory(
            owner = this,
            appContext = requireContext().applicationContext,
            args = VMArgs(
                dateEpoch = dateEpoch,
                exerciseId = exerciseId,
                totalSets = totalSets,
                totalReps = totalReps,
                recoverySeconds = recoverySeconds,
                fromCalendar = fromCalendar,
                isStepBased = trackSteps,
                gender = gender,
                isExtra = isExtra
            )
        )
        vm = ViewModelProvider(this, factory)[ExerciseSessionViewModel::class.java]
    }

    @SuppressLint("MissingInflatedId")
    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?
    ): View {
        val view = inflater.inflate(R.layout.bottom_sheet_exercise_details, container, false)

        // Toolbar
        view.findViewById<MaterialToolbar>(R.id.toolbar).apply {
            title = name
            setNavigationOnClickListener { dismiss() }

            menu.clear()
            inflateMenu(R.menu.menu_exercise)

            val canEditDelete = isUserCreated && showEditDelete
            menu.findItem(R.id.action_edit_exercise)?.isVisible = canEditDelete
            menu.findItem(R.id.action_delete_exercise)?.isVisible = canEditDelete

            setOnMenuItemClickListener {
                when (it.itemId) {
                    R.id.action_edit_exercise -> {
                        parentFragmentManager.setFragmentResult(
                            "exercise_edit",
                            Bundle().apply { putInt("exerciseId", exerciseId) }
                        )
                        dismiss()
                        true
                    }

                    R.id.action_delete_exercise -> {
                        com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
                            .setTitle("Elimina Esercizio")
                            .setMessage("Vuoi eliminare \"$name\"?")
                            .setPositiveButton("Elimina") { _, _ ->
                                parentFragmentManager.setFragmentResult(
                                    "exercise_deleted",
                                    Bundle().apply { putInt("exerciseId", exerciseId) }
                                )
                                dismiss()
                            }
                            .setNegativeButton("Annulla", null)
                            .show()
                        true
                    }

                    else -> false
                }
            }
        }

        // Testi base
        view.findViewById<TextView>(R.id.tvMuscleGroup).text = muscleGroup
        view.findViewById<TextView>(R.id.tvExerciseDescription).text = description

        // Recupero (sopra il timer)
        recoveryRow = view.findViewById(R.id.recoveryRow)
        tvRecovery = view.findViewById(R.id.tvRecovery)
        if (recoverySeconds > 0) {
            recoveryRow.visibility = View.VISIBLE
            tvRecovery.text = "Recupero: $recoverySeconds s"
        } else {
            recoveryRow.visibility = View.GONE
        }

        // GIF / placeholder
        val gifContainer = view.findViewById<View>(R.id.gifContainer)
        val gifView = view.findViewById<ImageView>(R.id.ivExerciseGif)
        val tvNoGif = view.findViewById<TextView>(R.id.textGifPlaceholder)

        if (gifUri.isNotBlank()) {
            gifContainer.visibility = View.VISIBLE
            gifView.visibility = View.VISIBLE
            tvNoGif.visibility = View.GONE
            Glide.with(this).asGif().load(gifUri).into(gifView)
        } else {
            gifContainer.visibility = View.GONE
        }

        // UI refs
        timerGroup = view.findViewById(R.id.timerGroup)
        workChrono = view.findViewById(R.id.workChronometer)
        btnPrimaryTimer = view.findViewById(R.id.btnPrimaryTimer)
        recoveryLabel = view.findViewById(R.id.recoveryCountdown)
        btnSkipRecovery = view.findViewById(R.id.btnSkipRecovery)
        btnCompleted = view.findViewById(R.id.btnCompleted)
        timerSetLabel = view.findViewById(R.id.timerSetLabel)
        btnPauseResume = view.findViewById(R.id.btnPauseResume)

        // Step counter
        stepCounter = StepCounter(requireContext())
        PermissionHelper.ensureActivityRecognitionPermission(requireActivity()) {
            vm.bindStepCounter(stepCounter)
        }

        // Sezione timer visibile solo se arrivo dal calendario
        timerGroup.visibility = if (fromCalendar) View.VISIBLE else View.GONE

        // Clicks -> VM
        btnPrimaryTimer.setOnClickListener {
            val isExtraFromCalendar = isExtra && fromCalendar
            if(!canStartForThisExercise()) return@setOnClickListener
            if (isExtraFromCalendar) {
                when (vm.state.value.phase) {
                    Phase.IDLE, Phase.PAUSED -> vm.startWork()
                    Phase.WORKING -> vm.stopWorkStartRecovery()
                    else -> Unit
                }
            } else {
                when (vm.state.value.phase) {
                    Phase.IDLE -> vm.startWork()
                    Phase.WORKING -> vm.stopWorkStartRecovery()
                    Phase.PAUSED -> vm.startWork()
                    Phase.RECOVERY -> Unit
                    Phase.COMPLETED -> Unit
                }
            }
        }

        btnSkipRecovery.setOnClickListener { vm.skipRecovery() }
        btnCompleted.setOnClickListener { vm.finishExercise() }

        btnPauseResume.setOnClickListener {
            if (!fromCalendar || !isExtra) return@setOnClickListener
            when (vm.state.value.phase) {
                Phase.WORKING -> vm.pauseWork()
                Phase.PAUSED -> vm.startWork()
                else -> Unit
            }
        }

        // Stato + eventi
        viewLifecycleOwner.lifecycleScope.launch {
            viewLifecycleOwner.repeatOnLifecycle(Lifecycle.State.STARTED) {
                launch { vm.state.collect { render(it) } }
                launch {
                    vm.events.collect { evt ->
                        if (evt is ExerciseSessionViewModel.Event.Completed) {
                            showCompletationDialog(vm.state.value)
                        }
                    }
                }
            }
        }

        return view
    }

    //  Rendering UI
    private fun render(s: ExerciseSessionViewModel.UiState) {

        val calendarReadMode = fromCalendar && !isToday && s.phase != Phase.COMPLETED
        if(calendarReadMode) {
            workChrono.stop()
            timerGroup.isVisible = false
            btnPrimaryTimer.isVisible = false
            recoveryLabel.isVisible = false
            btnSkipRecovery.isVisible = false
            btnPauseResume.isVisible = false
            btnCompleted.isVisible = false

            return
        }

        if (isExtra) {
            timerSetLabel.isVisible = true
            timerSetLabel.text = "Durata Sessione"
        } else {
            timerSetLabel.isVisible = true
            val shownSet = s.currentSet.coerceIn(1, s.totalSets)
            timerSetLabel.text = "Serie $shownSet/${s.totalSets}"
        }

        val isExtraFromCalendar = isExtra && fromCalendar

        // CASO EXTRA + CALENDARIO
        if (isExtraFromCalendar) {

            // cronometro sempre allineato al valore di stato
            workChrono.base = SystemClock.elapsedRealtime() - s.workElapsedMsCurrent

            when (s.phase) {
                Phase.IDLE -> {
                    workChrono.stop()

                    btnPrimaryTimer.isVisible = true
                    btnPrimaryTimer.isEnabled = true
                    btnPrimaryTimer.text = "Avvia sessione"

                    // QUI: all’inizio il pulsante pausa NON deve vedersi
                    btnPauseResume.isVisible = false
                    btnPauseResume.isEnabled = false

                    recoveryLabel.isVisible = false
                    btnSkipRecovery.isVisible = false
                    btnCompleted.isVisible = false
                }

                Phase.WORKING -> {
                    workChrono.start()

                    btnPrimaryTimer.isVisible = true
                    btnPrimaryTimer.isEnabled = true
                    btnPrimaryTimer.text = "Termina"

                    btnPauseResume.isVisible = true
                    btnPauseResume.isEnabled = true
                    btnPauseResume.text = "Pausa"

                    recoveryLabel.isVisible = false
                    btnSkipRecovery.isVisible = false
                    btnCompleted.isVisible = false
                }

                Phase.PAUSED -> {
                    workChrono.stop()

                    btnPrimaryTimer.isVisible = true
                    btnPrimaryTimer.isEnabled = true
                    btnPrimaryTimer.text = "Termina"

                    btnPauseResume.isVisible = true
                    btnPauseResume.isEnabled = true
                    btnPauseResume.text = "Riprendi"

                    recoveryLabel.isVisible = false
                    btnSkipRecovery.isVisible = false
                    btnCompleted.isVisible = false
                }

                Phase.RECOVERY -> {
                    workChrono.stop()

                    btnPrimaryTimer.isVisible = true
                    btnPrimaryTimer.isEnabled = false
                    btnPrimaryTimer.text = "In recupero..."

                    btnPauseResume.isVisible = false
                    recoveryLabel.isVisible = true
                    recoveryLabel.text = "Recupero: ${vm.formatMs(s.recoveryRemainingMs)}"
                    btnSkipRecovery.isVisible = true
                    btnCompleted.isVisible = false
                }

                Phase.COMPLETED -> {
                    workChrono.stop()
                    btnPrimaryTimer.isVisible = false
                    btnPauseResume.isVisible = false
                    recoveryLabel.isVisible = false
                    btnSkipRecovery.isVisible = false
                    btnCompleted.isVisible = true
                }
            }

            return
        }

        // CASO STANDARD (non extra o non da calendario)
        btnPauseResume.isVisible = false

        when (s.phase) {
            Phase.IDLE -> {
                workChrono.stop()
                workChrono.base = SystemClock.elapsedRealtime()

                btnPrimaryTimer.isVisible = true
                btnPrimaryTimer.isEnabled = true
                btnPrimaryTimer.text = "Avvia serie"

                recoveryLabel.isVisible = false
                btnSkipRecovery.isVisible = false
                btnCompleted.isVisible = false
            }

            Phase.WORKING -> {
                workChrono.base = SystemClock.elapsedRealtime() - s.workElapsedMsCurrent
                workChrono.start()

                btnPrimaryTimer.isVisible = true
                btnPrimaryTimer.isEnabled = true
                btnPrimaryTimer.text = "Termina serie"

                recoveryLabel.isVisible = false
                btnSkipRecovery.isVisible = false
                btnCompleted.isVisible = false
            }

            Phase.PAUSED -> {
                workChrono.stop()
                btnPrimaryTimer.isVisible = true
            }

            Phase.RECOVERY -> {
                workChrono.stop()

                btnPrimaryTimer.isVisible = true
                btnPrimaryTimer.isEnabled = false
                btnPrimaryTimer.text = "In recupero..."

                recoveryLabel.isVisible = true
                recoveryLabel.text = "Recupero: ${vm.formatMs(s.recoveryRemainingMs)}"
                btnSkipRecovery.isVisible = true
                btnCompleted.isVisible = false
            }

            Phase.COMPLETED -> {
                workChrono.stop()
                btnPrimaryTimer.isVisible = false
                recoveryLabel.isVisible = false
                btnSkipRecovery.isVisible = false
                btnCompleted.isVisible = true
            }
        }
    }

    private fun showCompletationDialog(s: ExerciseSessionViewModel.UiState) {
        val work = formatDuration(s.totalWorkMs)
        val recovery = formatDuration(s.totalRecoveryMs)
        val tot = formatDuration(s.totalWorkMs + s.totalRecoveryMs)

        val msg = buildString {
            appendLine("Tempo d'esecuzione: $work")
            appendLine("Tempo di riposo: $recovery")
            appendLine("Tempo totale: $tot")
            if (s.steps > 0 || s.distanceKm > 0) {
                appendLine()
                appendLine()
                appendLine("Passi totali: ${s.steps}")
                appendLine("Distanza percorsa: ${s.distanceKm} km")
            }
        }

        com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
            .setTitle("Esercizio $name Completato!")
            .setMessage(msg)
            .setCancelable(false)
            .setPositiveButton("OK") { _, _ ->
                requireActivity()
                    .supportFragmentManager
                    .setFragmentResult(RESULT_EXERCISE_COMPLETED, Bundle())
                dismiss()
            }
            .show()
    }

    private fun canStartForThisExercise(): Boolean {
        val s = vm.state.value

        // Se il VM non ha ancora sessione -> ok
        if (s.sessionId == 0L) return true

        // Se è la stessa exerciseId -> stai semplicemente riaprendo la stessa sessione
        if (s.exerciseId == exerciseId) return true

        // qui: c’è una sessione di un altro esercizio
        val isBusy = when (s.phase) {
            Phase.WORKING,
            Phase.RECOVERY,
            Phase.PAUSED -> true     // se vuoi bloccare anche se è in pausa
            else -> false
        }

        if (isBusy) {
            Toast.makeText(
                requireContext(),
                "Hai già un esercizio in corso. Termina o metti in pausa quello prima di iniziarne un altro.",
                Toast.LENGTH_SHORT
            ).show()
            return false
        }

        // se è IDLE/COMPLETED puoi tecnicamente riusare il VM per un nuovo esercizio
        return true
    }

    @Deprecated("Deprecated in AndroidX", ReplaceWith("registerForActivityResult(...)"))
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        PermissionHelper.handleActivityRecognitionResult(
            requestCode,
            grantResults,
            onGranted = { vm.bindStepCounter(stepCounter) },
            onDenied = {
                Toast.makeText(requireContext(), "Permessi non abilitati", Toast.LENGTH_SHORT)
                    .show()
            }
        )
    }

    override fun onDestroyView() {
        super.onDestroyView()
        val s = vm.state.value
        val isRunningOrPaused = s.phase == Phase.WORKING || s.phase == Phase.PAUSED
        if (!trackSteps || !isRunningOrPaused) {
            stepCounter?.stop()
            vm.bindStepCounter(null)
        }
    }
}