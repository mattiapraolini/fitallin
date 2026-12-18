package com.example.fitallinproj.fragments.stats

import android.annotation.SuppressLint
import android.content.Context
import android.os.Bundle
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import androidx.fragment.app.Fragment
import androidx.lifecycle.lifecycleScope
import com.example.fitallinproj.MainActivity
import com.example.fitallinproj.adapter.CompletedAdapter
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.databinding.FragmentStatsBinding
import com.example.fitallinproj.helpers.computeDailyMet
import com.example.fitallinproj.helpers.showStatsBottomSheet
import com.example.fitallinproj.model.CompletedRow
import com.example.fitallinproj.viewmodel.RecordViewModel
import com.example.fitallinproj.views.StatsLineChartView
import com.example.fitallinproj.entity.RecordType
import com.example.fitallinproj.util.formatHhMm
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.text.SimpleDateFormat
import java.util.*
import kotlin.math.pow
import kotlin.math.roundToInt
import android.graphics.Color
import android.graphics.Typeface
import androidx.core.content.ContextCompat
import androidx.lifecycle.ViewModelProvider
import com.example.fitallinproj.R
import com.example.fitallinproj.adapter.MaxStrengthPagerAdapter
import com.example.fitallinproj.helpers.TdeeCalculation
import com.example.fitallinproj.entity.MaxStrengthItem
import com.example.fitallinproj.util.KcalProgressMode
import com.example.fitallinproj.util.NutritionProgressColor
import com.example.fitallinproj.viewmodel.AcquaViewModel
import com.example.fitallinproj.viewmodel.PastoViewModel
import com.github.mikephil.charting.charts.BarChart
import com.github.mikephil.charting.components.LimitLine
import com.github.mikephil.charting.components.XAxis
import com.github.mikephil.charting.data.BarData
import com.github.mikephil.charting.data.BarDataSet
import com.github.mikephil.charting.data.BarEntry
import com.github.mikephil.charting.formatter.IndexAxisValueFormatter
import kotlinx.coroutines.*
import java.time.LocalDate
import java.time.format.DateTimeFormatter

class StatsFragment : Fragment() {

    private var _binding: FragmentStatsBinding? = null
    private val binding get() = _binding!!

    private lateinit var recordViewModel: RecordViewModel
    private var adapter: CompletedAdapter = CompletedAdapter()
    private val prefsName = "profilePrefs"
    private var date: LocalDate = LocalDate.now()
    private var targetWeight: Float = 0f
    private var bmr: Int = 0
    private var tdee: Int = 0
    private lateinit var tvWeightStart: TextView
    private lateinit var tvWeightCurrent: TextView
    private lateinit var tvWeightGoal: TextView
    private lateinit var progressWeightGoal: ProgressBar
    private lateinit var tvWeightProgressPercent: TextView

    private lateinit var barChart: BarChart
    private lateinit var acquaVM: AcquaViewModel
    private lateinit var pastoVM: PastoViewModel
    private var obiettivoAcqua = 2.0f // valore di default in litri

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FragmentStatsBinding.inflate(inflater, container, false)

        // INIZIALIZZA VIEWS DEL PESO OBIETTIVO
        tvWeightStart = binding.tvWeightStart
        tvWeightCurrent = binding.tvWeightCurrent
        tvWeightGoal = binding.tvWeightGoal
        progressWeightGoal = binding.progressWeightGoal
        tvWeightProgressPercent = binding.tvWeightProgressPercent

        return binding.root
    }

    @SuppressLint("DefaultLocale")
    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        // da "Diario dei pasti"(Acqua e Macronutrienti)
        barChart = view.findViewById(R.id.barChartAcqua)
        acquaVM = ViewModelProvider(this)[AcquaViewModel::class.java]
        pastoVM = ViewModelProvider(this)[PastoViewModel::class.java]
        caricaDati()

        recordViewModel = (activity as MainActivity).recordViewModel

        recordViewModel.allRecords.observe(viewLifecycleOwner) { records ->

            // SharedPreferences per i dati generali del profilo
            val profilePrefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)
            val gender = profilePrefs.getString("gender", "Maschio") ?: "Maschio"
            val age = profilePrefs.getInt("age", 25)
            val lifestyle = profilePrefs.getString("lifestyle", "Moderatamente attivo")


            // FILTRO RECORD
            val biometricRecord = records.filter { it.type == RecordType.BIOMETRIC }.maxByOrNull { it.date }

            val performanceRecords = records.filter { it.type == RecordType.PERFORMANCE }

            fun lastMax(exercise: String): Float? =
                performanceRecords
                    .filter { it.exercise == exercise }
                    .maxByOrNull { it.date }
                    ?.max

            val maxItems = listOf(
                MaxStrengthItem("Squat", lastMax("Squat")),
                MaxStrengthItem("Stacco", lastMax("Stacco da terra")),
                MaxStrengthItem("Distensioni", lastMax("Distensioni su panca"))
            )

            binding.vpMaxStrength.adapter =
                MaxStrengthPagerAdapter(maxItems) { exercise ->
                    showMaxInfo()
                }

            if (biometricRecord != null) {

                // BMI
                val peso = biometricRecord.weight ?: 0f
                val altezzaM = (biometricRecord.height ?: 0f) / 100f

                if (altezzaM > 0) {
                    val bmi = peso / altezzaM.pow(2)
                    binding.tvBMIValue.text = String.format("%.1f", bmi)
                    binding.bmiBarView.bmi = bmi

                    // Categoria di peso
                    val bmiCategory = when {
                        bmi < 18.5 -> "Sottopeso"
                        bmi < 25 -> "Normopeso"
                        bmi < 30 -> "Sovrappeso"
                        else -> "Obesità"
                    }
                    binding.tvBmiCategory.text = "Categoria di peso: $bmiCategory"
                } else {
                    binding.tvBMIValue.text = "--"
                    binding.bmiBarView.bmi = 0f
                    binding.tvBmiCategory.text = "Categoria di peso: --"
                }

                // Massa magra e grassa
                val leanMass: Double
                val fatMass: Double

                // Controllo -> circonferenze(facoltative)
                // Presenti -> formula US Navy
                val hasCircumferences = biometricRecord.waist != null && biometricRecord.neck != null && biometricRecord.hips != null


                if (hasCircumferences) {
                    // --- US NAVY FORMULA ---
                    val waist = biometricRecord.waist!!
                    val neck = biometricRecord.neck!!
                    val hips = biometricRecord.hips ?: 0f // solo donne

                    leanMass = if (gender == "Maschio") {
                        // Uomini: 495 / (1.0324 - 0.19077 * log10(waist - neck) + 0.15456 * log10(height)) - 450
                        val bodyFatPercent = 495 / (1.0324 - 0.19077 * kotlin.math.log10(waist - neck) + 0.15456 * kotlin.math.log10(biometricRecord.height!!)) - 450
                        peso * (1 - bodyFatPercent / 100)
                    } else {
                        // Donne: 495 / (1.29579 - 0.35004 * log10(waist + hips - neck) + 0.22100 * log10(height)) - 450
                        val bodyFatPercent = 495 / (1.29579 - 0.35004 * kotlin.math.log10(waist + hips - neck) + 0.22100 * kotlin.math.log10(biometricRecord.height!!)) - 450
                        peso * (1 - bodyFatPercent / 100)
                    }
                    fatMass = peso - leanMass
                } else {
                    // --- BOER FORMULA (fallback) ---
                    leanMass = if (gender == "Maschio") {
                        1.1 * peso - 128 * (peso / (biometricRecord.height ?: 1).toDouble()).pow(2)
                    } else {
                        1.07 * peso - 148 * (peso / (biometricRecord.height ?: 1).toDouble()).pow(2)
                    }
                    fatMass = peso - leanMass
                }

                val leanPercent = ((leanMass / peso) * 100).coerceIn(0.0, 100.0)
                val leanPercentInt = leanPercent.roundToInt()
                val fatPercent = ((fatMass / peso) * 100).coerceIn(0.0, 100.0)
                val fatPercentInt = fatPercent.roundToInt()

                binding.circularProgressLeanMass.progress = leanPercentInt
                binding.tvLeanMassValue.text = "$leanPercentInt%"

                binding.circularProgressFatMass.progress = fatPercentInt
                binding.tvFatMassValue.text = "$fatPercentInt%"

                // Inizializza PESO OBIETTIVO e pesi necessari
                val goalPrefs = requireContext().getSharedPreferences("goalsPrefs", Context.MODE_PRIVATE)

                // 1) Target salvato
                val targetWeightPref = goalPrefs.getString("weightTarget", null)?.toFloatOrNull() ?: 0f
                targetWeight = targetWeightPref

                // 2) Peso iniziale salvato quando l'utente ha impostato l'obiettivo
                val startWeight = goalPrefs.getFloat("initialWeightAtGoal", 0f)

                // 3) Peso corrente = ultima misurazione biometrica
                val biometricLatest = records
                    .filter { it.type == RecordType.BIOMETRIC }
                    .maxByOrNull { it.date }

                val currentWeight = biometricLatest?.weight ?: startWeight

                // 4) Aggiornamento UI
                tvWeightStart.text = "${startWeight} kg"
                tvWeightCurrent.text = "${currentWeight} kg"

                tvWeightGoal.text = if (targetWeight > 0f) {
                    "${targetWeight} kg"
                } else {
                    "-- kg"
                }

                // 5) Aggiorna barra
                updateWeightProgress(currentWeight)

                // CARICO DATI SESSIONS
                viewLifecycleOwner.lifecycleScope.launch(Dispatchers.IO) {
                    val db = AppDatabase.getInstance(requireContext())
                    val summary = db.exerciseSessionDao().getDailySummary(date)
                    val sessions = db.exerciseSessionDao().getCompletedSessions(date)
                    val stats = computeDailyMet(db, date)

                    val todayKcal = pastoVM.getKcalTotaliByData(date.toString())

                    val rows = sessions.map { s ->
                        val name = db.exerciseDao().getExerciseById(s.exerciseId)?.name
                            ?: "Esercizio ${s.exerciseId}"
                        val muscleGroup = db.exerciseDao().getExerciseById(s.exerciseId)?.muscleGroup
                        CompletedRow(
                            exerciseId = s.exerciseId,
                            exerciseName = name,
                            workMs = s.totalWorkMs,
                            recoveryMs = s.totalRecoveryMs,
                            sets = s.totalSets,
                            steps = s.steps,
                            distanceKm = s.distanceKm,
                            muscleGroup = muscleGroup.toString()
                        )
                    }

                    val totalMs = summary.workMs + summary.recoveryMs

                    // Formato: "1 h e 20 min"
                    val durata = formatHhMm(totalMs)

                    // Valore numerico in ORE per i calcoli
                    val durataOreDouble = totalMs / 1000.0 / 60.0 / 60.0

                    // Stringhe SOLO per la UI, con Locale italiano (usa la virgola)
                    val distanzaKmDouble = summary.distanceKm
                    val distanzaStr = String.format(Locale.ITALY, "%.2f", distanzaKmDouble)

                    // MET medio ponderato del giorno
                    val met = stats.weightedMet

                    // Calorie bruciate: qui usiamo il double, NON la stringa
                    val calorieBruciate = peso.toDouble() * met * durataOreDouble
                    val calorieBruciateInt = calorieBruciate.toInt()

                    val result = TdeeCalculation.calculate(
                        gender = gender,
                        age = age,
                        weightKg = biometricRecord.weight ?: 0f,
                        heightCm = biometricRecord.height ?: 0f,
                        lifestyle = lifestyle ?: "Moderatamente attivo",
                        caloriesBurned = calorieBruciate
                    )
                    launch(Dispatchers.Main) {
                        bmr = result.first
                        tdee = result.second

                    }

                    withContext(Dispatchers.Main) {
                        binding.tvDurataValue.text = durata
                        binding.tvDistanzaValue.text = "$distanzaStr km"
                        binding.tvCaloriesValue.text = "$calorieBruciateInt kcal"

                        //BMR
                        binding.circularProgressBMR.progress = todayKcal
                        binding.circularProgressBMR.max = bmr
                        binding.tvRestingMetabolismValue.text = "$bmr kcal"
                        //colorazione in modalità "semplice"
                        val bmrColor = NutritionProgressColor.getKcalProgressColor(
                            context = requireContext(),
                            kcalTotali = todayKcal,
                            bmr = bmr,
                            tdee = tdee,
                            mode = KcalProgressMode.BMR_SIMPLE
                        )

                        //TDEE
                        binding.circularProgressTDEE.progress = todayKcal
                        binding.circularProgressTDEE.max = tdee
                        binding.tvFabbisognoGiornalieroValue.text = "$tdee kcal"
                        //colorazione modalità a più colori
                        val tdeeColor = NutritionProgressColor.getKcalProgressColor(
                            context = requireContext(),
                            kcalTotali = todayKcal,
                            bmr = bmr,
                            tdee = tdee,
                            mode = KcalProgressMode.TDEE_RANGE
                        )

                        // Colore progresso BMR e TDEE centralizzato
                        binding.circularProgressBMR.setIndicatorColor(bmrColor)
                        binding.circularProgressTDEE.setIndicatorColor(tdeeColor)
                    }

                    val prefs = requireContext().getSharedPreferences("statsPrefs", Context.MODE_PRIVATE)
                    prefs.edit()
                        .putFloat("tdee", tdee.toFloat())
                        .putFloat("bmr", bmr.toFloat())
                        .apply()

                    adapter.submitList(rows)
                }

            } else {
                // Nessun record biometrico disponibile
                binding.tvBMIValue.text = "--"
                binding.bmiBarView.bmi = 0f

                binding.circularProgressLeanMass.progress = 0
                binding.tvLeanMassValue.text = "0%"

                binding.circularProgressFatMass.progress = 0
                binding.tvFatMassValue.text = "0%"

                binding.cardWeightGoal.visibility = View.GONE       // Card Obiettivo di peso -> SCOMPARE
                binding.cardNoWeightGoal.visibility = View.VISIBLE  // Banner Obiettivo di peso -> COMPARE

                binding.circularProgressBMR.progress = 0
                binding.tvRestingMetabolismValue.text = "-- Kcal"

                binding.tvDurataValue.text = "0 min"
                binding.tvDistanzaValue.text = "0 Km"
                binding.tvCaloriesValue.text = "0 Kcal"

                binding.circularProgressTDEE.progress = 0
                binding.tvFabbisognoGiornalieroValue.text = "-- Kcal"
            }
        }

        // --- CLICK LISTENER PER INFO ---
        binding.ivBmiInfo.setOnClickListener { showBmiInfo() }
        binding.ivCaloriesInfo.setOnClickListener { showCaloriesInfo() }
        binding.ivDurataInfo.setOnClickListener { showDurationInfo() }
        binding.ivDistanzaInfo.setOnClickListener { showDistanceInfo() }
        binding.ivLeanMassInfo.setOnClickListener { showLeanMassInfo() }
        binding.ivFatMassInfo.setOnClickListener { showFatMassInfo() }
        binding.ivRestingMetabolismInfo.setOnClickListener { showBmrInfo() }
        binding.ivFabbisognoGiornalieroInfo.setOnClickListener { showTdeeInfo() }
        binding.ivWeightGoalInfo.setOnClickListener { showWeightGoalInfo() }
        binding.ivWaterInfo.setOnClickListener { showStatsBottomSheet(
            context = requireContext(),
            title = "Consumo settimanale di acqua",
            description = "Il grafico mostra il consumo di acqua registrato negli ultimi 7 giorni. " +
                    "Ogni barra rappresenta la quantità totale di acqua bevuta in quel giorno " +
                    "rispetto all’obiettivo giornaliero impostato. Mantenere una buona idratazione " +
                    "aiuta la termoregolazione, le prestazioni fisiche e la concentrazione " +
                    "durante la giornata."
        )}
    }

    // funzione percentuale progresso "Peso obiettivo"
    private fun updateWeightProgress(currentWeight: Float) {

        // INIZIALIZZA PESO OBIETTIVO E PESI
        val goalPrefs = requireContext().getSharedPreferences("goalsPrefs", Context.MODE_PRIVATE)

        val startWeight = goalPrefs.getFloat("initialWeightAtGoal", 0f)
        val target = targetWeight

        if (target != startWeight) {
            val progress = ((currentWeight - startWeight) / (target - startWeight)) * 100
            val progressCoerced = progress.coerceIn(0f, 100f)

            progressWeightGoal.progress = progressCoerced.toInt()
            tvWeightProgressPercent.text = "${progressCoerced.toInt()}%"
        } else {
            progressWeightGoal.progress = 0
            tvWeightProgressPercent.text = "0%"
        }
    }

    // FUNZIONI PER BOTTOM SHEETS
    private fun showBmiInfo() {
        lifecycleScope.launch {
            val prefs = requireContext().getSharedPreferences(prefsName, 0)
            val gender = prefs.getString("gender", "Non specificato") ?: "Non specificato"

            val description = when (gender) {
                "Maschio" -> "Gli uomini tendono ad avere più massa muscolare: un BMI alto potrebbe non indicare un eccesso di grasso."
                "Femmina" -> "Le donne tendono ad avere più massa grassa: a parità di BMI potrebbero avere un rischio maggiore."
                else -> "Il BMI è un indicatore generale e va interpretato insieme ad altri parametri di salute."
            }

            showStatsBottomSheet(
                requireContext(),
                title = "Indice di Massa Corporea (BMI)",
                description = description,
                gender = gender
            ) { container ->
                val records = recordViewModel.allRecords.value?.filter { it.type == RecordType.BIOMETRIC } ?: emptyList()
                val bmiData = records.take(10)
                    .reversed()
                    .map { record ->
                        val dateStr = SimpleDateFormat("dd/MM", Locale.getDefault()).format(Date(record.date))
                        val bmi = (record.weight ?: 0f) / ((record.height ?: 1f) / 100f).pow(2)
                        dateStr to bmi.toFloat()
                    }

                if (bmiData.isNotEmpty()) {
                    val chartView = StatsLineChartView(requireContext())
                    chartView.setChartData(StatsLineChartView.ChartType.BMI, bmiData)
                    container.addView(chartView)
                } else {
                    val textView = TextView(requireContext()).apply {
                        text = "Nessun dato disponibile"
                        textSize = 16f
                        setPadding(16, 32, 16, 32)
                        gravity = Gravity.CENTER
                    }
                    container.addView(textView)
                }
            }
        }
    }

    private fun showWeightGoalInfo() {
        lifecycleScope.launch {
            showStatsBottomSheet(
                requireContext(),
                title = "Andamento Peso Obiettivo",
                description = "Questo grafico mostra l'evoluzione del peso dall'inizio fino all'obiettivo impostato."
            ) { container ->

                // Recupero preferenze obiettivo
                val goalPrefs = requireContext().getSharedPreferences("goalsPrefs", Context.MODE_PRIVATE)
                val startWeight = goalPrefs.getFloat("initialWeightAtGoal", 0f)
                val startGoalDate = goalPrefs.getLong("startGoalDate", 0L) // timestamp del primo peso valido
                val targetWeightPref = goalPrefs.getString("weightTarget", null)?.toFloatOrNull() ?: 0f
                val useDate = goalPrefs.getBoolean("useDate", false)
                val goalDate = goalPrefs.getString("weightDate", null)

                // Convertiamo goalDate -> timestamp
                val goalTimestamp: Long? = if (useDate && !goalDate.isNullOrBlank()) {
                    try {
                        val formatter = SimpleDateFormat("dd/MM/yyyy", Locale.getDefault())
                        formatter.parse(goalDate)?.time
                    } catch (_: Exception) { null }
                } else null

                // Recupero TUTTI i record biometrici
                val allBiometric = recordViewModel.allRecords.value
                    ?.filter { it.type == RecordType.BIOMETRIC }
                    ?: emptyList()

                // Filtra SOLO le misurazioni tra "Inizio" e "Obiettivo"(se questo ha una data)
                val records = allBiometric.filter { record ->
                    record.date > startGoalDate && (goalTimestamp?.let { record.date <= it } ?: true) // 1) esclude misurazioni precedenti e al peso iniziale dell’obiettivo 2) limita fino alla data target se presente
                }.sortedBy { it.date }


                val weightData = mutableListOf<Pair<String, Float>>()

                // Primo punto = peso iniziale obiettivo
                if (startWeight > 0f) {
                    weightData.add("Inizio\n${startWeight} kg" to startWeight)
                }

                // Punti intermedi = misurazioni biometriche
                records.forEach { record ->
                    val dateStr = SimpleDateFormat("dd/MM", Locale.getDefault()).format(Date(record.date))
                    val weight = record.weight ?: return@forEach
                    weightData.add("$dateStr\n${weight} kg" to weight)
                }


                // Ultimo punto = obiettivo finale
                if (targetWeightPref > 0f) {
                    val label = if (useDate && !goalDate.isNullOrBlank()) {
                        "TARGET_DATE::$goalDate\n${targetWeightPref} kg"
                    } else {
                        "TARGET_FIXED::Obiettivo\n${targetWeightPref} kg"
                    }
                    weightData.add(label to targetWeightPref)
                }


                // Mostra grafico altrimenti messaggio vuoto
                if (weightData.isNotEmpty()) {
                    val chartView = StatsLineChartView(requireContext())
                    chartView.setChartData(StatsLineChartView.ChartType.WEIGHT, weightData)
                    container.addView(chartView)
                } else {
                    val textView = TextView(requireContext()).apply {
                        text = "Nessun dato disponibile"
                        textSize = 16f
                        setPadding(16, 32, 16, 32)
                        gravity = Gravity.CENTER
                    }
                    container.addView(textView)
                }
            }
        }
    }


    private fun showCaloriesInfo() {
        lifecycleScope.launch {
            val db = AppDatabase.getInstance(requireContext())
            val dailyMet = computeDailyMet(db, date)

            showStatsBottomSheet(
                requireContext(),
                title = "Calorie Bruciate – Ultimi 10 Giorni",
                description = "Stima giornaliera = peso × MET_pesato × ore totali di attività.\n" + "• L’asse X rappresenta i giorni (formato GG/MM).\n" +
                    "• L’asse Y rappresenta le calorie totali bruciate in quel giorno (kcal).\n" +
                    "• Ogni punto indica la stima delle kcal consumate tramite le attività registrate.\n" +
                    "• I valori sono arrotondati alle kcal intere per una migliore leggibilità."
            ) { container ->
                val peso = recordViewModel.allRecords.value?.firstOrNull { it.type == RecordType.BIOMETRIC }?.weight?.toDouble() ?: 70.0
                val durataOre = dailyMet.totalMetMin / 60.0
                val calorie = peso * dailyMet.weightedMet * durataOre

                val dateStr = date.format(DateTimeFormatter.ofPattern("dd/MM"))
                val caloriesData = listOf(dateStr to calorie.toFloat())

                val chartView = StatsLineChartView(requireContext())
                chartView.setChartData(StatsLineChartView.ChartType.CALORIES, caloriesData)
                container.addView(chartView)
            }
        }
    }

    private fun showDurationInfo() {
        lifecycleScope.launch(Dispatchers.IO) {
            val db = AppDatabase.getInstance(requireContext())
            val today = LocalDate.now()
            val durationData = mutableListOf<Pair<String, Float>>()

            for (i in 9 downTo 0) {
                val date = today.minusDays(i.toLong())
                val summary = db.exerciseSessionDao().getDailySummary(date)
                val dateStr = date.format(DateTimeFormatter.ofPattern("dd/MM"))
                val durataOre = (summary.workMs + summary.recoveryMs) / 1000f / 60f / 60f
                durationData.add(dateStr to durataOre)
            }

            withContext(Dispatchers.Main) {
                showStatsBottomSheet(
                    requireContext(),
                    title = "Durata Attività - Ultimi 10 Giorni",
                    description = "• L’asse X rappresenta i giorni (formato GG/MM).\n" + "• L’asse Y rappresenta la durata totale dell’attività fisica in minuti.\n" +
                        "• Ogni punto indica i minuti di attività svolti in quel giorno.\n" +
                        "• I valori sono arrotondati per una migliore leggibilità."
                ) { container ->
                    val chartDurata = StatsLineChartView(requireContext())
                    chartDurata.setChartData(StatsLineChartView.ChartType.DURATION, durationData)
                    val tvDurata = TextView(requireContext()).apply {
                        text = "Durata giornaliera (ore)"
                        textSize = 16f
                        setPadding(16, 32, 16, 16)
                    }
                    container.addView(tvDurata)
                    container.addView(chartDurata)
                }
            }
        }
    }

    private fun showDistanceInfo() {
        lifecycleScope.launch(Dispatchers.IO) {
            val db = AppDatabase.getInstance(requireContext())
            val today = LocalDate.now()
            val distanceData = mutableListOf<Pair<String, Float>>()

            for (i in 9 downTo 0) {
                val date = today.minusDays(i.toLong())
                val summary = db.exerciseSessionDao().getDailySummary(date)
                val dateStr = date.format(DateTimeFormatter.ofPattern("dd/MM"))
                val distanza = summary.distanceKm.toFloat()
                distanceData.add(dateStr to distanza)
            }

            withContext(Dispatchers.Main) {
                showStatsBottomSheet(
                    requireContext(),
                    title = "Distanze Percorse - Ultimi 10 Giorni",
                    description =  "• L’asse X rappresenta i giorni (formato GG/MM).\n" + "• L’asse Y rappresenta la distanza totale percorsa in chilometri.\n" +
                        "• Ogni punto indica i km percorsi in quel giorno (camminata, corsa, ecc.).\n" +
                        "• I valori sono arrotondati alla prima cifra decimale per una migliore leggibilità."
                ) { container ->
                    val chartDistanza = StatsLineChartView(requireContext())
                    chartDistanza.setChartData(StatsLineChartView.ChartType.DISTANCE, distanceData)
                    val tvDistanza = TextView(requireContext()).apply {
                        text = "Distanza giornaliera (km)"
                        textSize = 16f
                        setPadding(16, 32, 16, 16)
                    }
                    container.addView(tvDistanza)
                    container.addView(chartDistanza)
                }
            }
        }
    }

    private fun showMaxInfo() {
        lifecycleScope.launch {
            showStatsBottomSheet(
                requireContext(),
                title = "Massimale",
                description = "Il massimale rappresenta il valore più alto registrato per il carico sollevato."
            ) { container ->

                val records = recordViewModel.allRecords.value
                    ?.filter { it.type == RecordType.PERFORMANCE }
                    ?: emptyList()

                // Lista esercizi fissa
                val exercises = listOf("Squat", "Stacco da terra", "Distensioni su panca")

                // Raggruppa record per esercizio e limita a 10 record recenti
                val recordsByExercise = exercises.associateWith { ex ->
                    records.filter { it.exercise == ex }
                        .sortedByDescending { it.date }
                        .take(10)
                        .reversed()
                        .map { record ->
                            val dateStr = SimpleDateFormat("dd/MM", Locale.getDefault()).format(Date(record.date))
                            dateStr to (record.max ?: 0f)
                        }
                }

                // Controlla se ci sono dati per almeno un esercizio
                if (recordsByExercise.all { it.value.isEmpty() }) {
                    val textView = TextView(requireContext()).apply {
                        text = "Nessun dato disponibile"
                        textSize = 16f
                        setPadding(16, 32, 16, 32)
                        gravity = Gravity.CENTER
                    }
                    container.addView(textView)
                    return@showStatsBottomSheet
                }

                // CREA TAB LAYOUT
                val tabLayout = com.google.android.material.tabs.TabLayout(requireContext())
                tabLayout.layoutParams = ViewGroup.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                )
                exercises.forEach { tabLayout.addTab(tabLayout.newTab().setText(it)) }
                container.addView(tabLayout)

                // CREA UN CONTAINER PER IL GRAFICO
                val chartContainer = LinearLayout(requireContext()).apply {
                    orientation = LinearLayout.VERTICAL
                    layoutParams = ViewGroup.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT,
                        ViewGroup.LayoutParams.WRAP_CONTENT
                    )
                }
                container.addView(chartContainer)

                // Funzione per aggiornare il grafico
                fun updateChart(exercise: String) {
                    chartContainer.removeAllViews() // ora funziona, è LinearLayout

                    val data = recordsByExercise[exercise]
                    if (!data.isNullOrEmpty()) {
                        val chartView = StatsLineChartView(requireContext())
                        chartView.setChartData(StatsLineChartView.ChartType.MAX, data)
                        chartContainer.addView(chartView)
                    } else {
                        val textView = TextView(requireContext()).apply {
                            text = "Nessun dato disponibile per $exercise"
                            textSize = 16f
                            setPadding(16, 32, 16, 32)
                            gravity = Gravity.CENTER
                        }
                        chartContainer.addView(textView)
                    }
                }

                // Mostra il grafico del primo esercizio di default
                updateChart(exercises.first())

                // Listener per cambio tab
                tabLayout.addOnTabSelectedListener(object : com.google.android.material.tabs.TabLayout.OnTabSelectedListener {
                    override fun onTabSelected(tab: com.google.android.material.tabs.TabLayout.Tab) {
                        updateChart(tab.text.toString())
                    }
                    override fun onTabUnselected(tab: com.google.android.material.tabs.TabLayout.Tab) {}
                    override fun onTabReselected(tab: com.google.android.material.tabs.TabLayout.Tab) {}
                })
            }
        }
    }

    private fun showLeanMassInfo() {
        showStatsBottomSheet(
            requireContext(),
            title = "Massa Magra",
            description = "La massa magra rappresenta il peso del corpo escluso il grasso. Include muscoli, ossa, acqua e organi."
        )
    }

    private fun showFatMassInfo() {
        showStatsBottomSheet(
            requireContext(),
            title = "Massa Grassa",
            description = "La massa grassa rappresenta il peso del corpo dovuto al grasso corporeo. Una percentuale equilibrata è importante per la salute."
        )
    }

    private fun showBmrInfo() {
        showStatsBottomSheet(
            requireContext(),
            title = "Metabolismo Basale (BMR)",
            description = """
                Il metabolismo basale indica quante calorie il corpo brucia a riposo per mantenere le funzioni vitali. 
                La formula utilizzata è la Mifflin-St Jeor:

                Uomini:
                10× peso(kg) +6.25× altezza(cm) −5× età +5
                
                Donne:
                10× peso(kg) +6.25× altezza(cm) −5× età −161

                Questa stima è utile per calcolare il fabbisogno calorico giornaliero (TDEE) in base allo stile di vita e all'attività fisica.
            """.trimIndent()
        )
    }

    private fun showTdeeInfo() {
        showStatsBottomSheet(
            requireContext(),
            title = "Fabbisogno Calorico Totale (Giornaliero) ",
            description = """
                Il TDEE (Total Daily Energy Expenditure) rappresenta il dispendio energetico totale giornaliero.
               
                
                Fattori tipici:
                • Sedentario ×1.2  
                • Leggermente attivo ×1.375  
                • Moderatamente attivo ×1.55  
                • Molto attivo ×1.725  
                • Estremamente attivo ×1.9
              
                Legenda colorazione progresso TDEE:
                In base alle calorie totali assunte oggi, il progresso calorico viene rappresentato
                con una sequenza di colori che indica la tua situazione energetica:
                1)Rosso
                • Calorie inferiori al BMR → apporto insufficiente per le funzioni vitali;
                2)Arancione
                • Calorie comprese tra BMR e (TDEE − 500kcal) → deficit calorico marcato 
                3)Giallo
                • Calorie tra (TDEE − 500 kcal) e TDEE → deficit lieve o mantenimento sostenibile;
                4)Verde
                • Calorie tra TDEE e TDEE+10% → range ottimale per mantenimento o aumento massa controllato;
                5)Giallo
                • Calorie tra TDEE+10% e TDEE+20% → surplus moderato;
                6)Rosso(scuro)
                • Superiori a TDEE+20% → surplus calorico eccessivo;
            """.trimIndent()
        )
    }

    private fun getLifestyleFactor(lifestyle: String?): Double {
        return when (lifestyle?.lowercase()?.trim()) {
            "sedentario" -> 1.2
            "leggermente attivo" -> 1.375
            "moderatamente attivo" -> 1.55
            "molto attivo" -> 1.725
            "estremamente attivo" -> 1.9
            else -> 1.55
        }
    }

    private fun caricaDati() {
        // Valore "obiettivo idrico"(da raggiungere al giorno: grandezza progress bar)
        val goalsPrefs = requireContext()
            .getSharedPreferences("goalsPrefs", Context.MODE_PRIVATE)
        obiettivoAcqua = goalsPrefs.getFloat("waterTargetLiters", 2.0f)

        val oggi = LocalDate.now()
        val ultimiSetteGiorni = oggi.minusDays(6)

        val entries = ArrayList<BarEntry>()
        val labels = ArrayList<String>()


        lifecycleScope.launch {
            for (i in 0..6) {
                val giorno = ultimiSetteGiorni.plusDays(i.toLong())
                val data = giorno.toString()
                val quantita = withContext(Dispatchers.IO) {
                    // trasformiamo la callback in sospensione
                    suspendCancellableCoroutine<Float> { cont ->
                        acquaVM.getAcquaByData(data) { q ->
                            cont.resume(q.toFloat(), null)
                        }
                    }
                }
                entries.add(BarEntry(i.toFloat(), quantita))
                labels.add(giorno.format(DateTimeFormatter.ofPattern("dd/MM")))
            }

            // Ora siamo sicuri che entries sia pieno
            mostraGrafico(entries, labels)
        }
    }

    private fun mostraGrafico(entries: List<BarEntry>, labels: List<String>) {

        // Lista colori personalizzata per ogni barra
        val barColor = entries.map { entry ->
            if (entry.y >= obiettivoAcqua) {
                ContextCompat.getColor(requireContext(), android.R.color.holo_green_light)   // Verde se raggiunto/superato
            } else {
                ContextCompat.getColor(requireContext(), android.R.color.holo_blue_dark)   // Blu se sotto l'obiettivo
            }
        }
        val set = BarDataSet(entries, "Quantità (L)")
        set.colors = barColor
        set.valueTextColor = ContextCompat.getColor(requireContext(), R.color.primary_accent)

        set.valueTextSize = 10f
        set.setDrawValues(true)             // mostra i dati sopra alla colonna
        barChart.setScaleEnabled(false)     // disabilita lo zoom
        barChart.setPinchZoom(false)       // disabilita lo zoom a due dita
        barChart.isDragEnabled = false     // disabilita lo spostamento del grafico

        val data = BarData(set)
        barChart.data = data

        // Impostazioni asse X
        val xAxis = barChart.xAxis
        xAxis.valueFormatter = IndexAxisValueFormatter(labels)
        xAxis.position = XAxis.XAxisPosition.BOTTOM
        xAxis.textColor = ContextCompat.getColor(requireContext(), R.color.textPrimary)
        xAxis.granularity = 1f
        xAxis.setDrawGridLines(false)

        // Asse Y sinistro
        val leftAxis = barChart.axisLeft
        leftAxis.textColor = ContextCompat.getColor(requireContext(), R.color.textPrimary)
        leftAxis.setDrawGridLines(true)
        leftAxis.gridColor = ContextCompat.getColor(requireContext(), R.color.textPrimary)
        leftAxis.axisMinimum = 0f

        // Asse destro disabilitato
        barChart.axisRight.isEnabled = false

        // Legenda e descrizione disabilitate
        barChart.legend.isEnabled = false
        barChart.description.isEnabled = false

        // Linea -> obiettivo idrico
        val limit = LimitLine(obiettivoAcqua, "${obiettivoAcqua}L")

        limit.lineColor = Color.RED
        limit.lineWidth = 2f
        limit.enableDashedLine(10f, 10f, 0f)

        // Impostazioni label
        limit.textColor = limit.lineColor  // colore testo
        limit.textSize = 14f             // dimensione testo
        limit.typeface = Typeface.DEFAULT_BOLD  // opzionale: grassetto

        // Posizione della label
        limit.labelPosition = LimitLine.LimitLabelPosition.RIGHT_TOP

        leftAxis.addLimitLine(limit)


        // Animazione
        barChart.animateY(1000)
        barChart.invalidate()
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}
