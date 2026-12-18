package com.example.fitallinproj.fragments.personal

import android.app.DatePickerDialog
import android.content.Context
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.CheckBox
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.fragment.app.Fragment
import androidx.lifecycle.lifecycleScope
import com.example.fitallinproj.MainActivity
import com.example.fitallinproj.R
import com.example.fitallinproj.entity.RecordType
import com.example.fitallinproj.viewmodel.GoalViewModel
import com.example.fitallinproj.viewmodel.RecordViewModel
import com.google.android.material.radiobutton.MaterialRadioButton
import com.google.android.material.snackbar.Snackbar
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import kotlinx.coroutines.launch
import java.util.Calendar

class GoalsFragment : Fragment() {

    private lateinit var waterRow: LinearLayout
    private lateinit var weightRow: LinearLayout

    private lateinit var waterExp: LinearLayout
    private lateinit var weightExp: LinearLayout

    private lateinit var waterValueText: TextView
    private lateinit var weightValueText: TextView

    private lateinit var waterAuto: MaterialRadioButton
    private lateinit var waterManual: MaterialRadioButton
    private lateinit var waterInputLayout: TextInputLayout
    private lateinit var waterEdit: TextInputEditText

    private lateinit var weightEdit: TextInputEditText
    private lateinit var dateCheckbox: CheckBox
    private lateinit var dateSelectorLayout: LinearLayout
    private lateinit var dateSelectedText: TextView

    private lateinit var recordViewModel: RecordViewModel
    private lateinit var goalViewModel: GoalViewModel

    private lateinit var saveWaterBtn: com.google.android.material.button.MaterialButton
    private lateinit var saveWeightBtn: com.google.android.material.button.MaterialButton

    private lateinit var waterArrow: ImageView
    private lateinit var weightArrow: ImageView

    private val prefsName = "goalsPrefs"
    private var loadingPrefs = false


    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        return inflater.inflate(R.layout.fragment_goals, container, false)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        // --- Bind views ---
        waterRow = view.findViewById(R.id.waterGoalRow)
        weightRow = view.findViewById(R.id.weightGoalRow)

        waterExp = view.findViewById(R.id.waterExpandable)
        weightExp = view.findViewById(R.id.weightExpandable)

        waterValueText = view.findViewById(R.id.waterValueText)
        weightValueText = view.findViewById(R.id.weightValueText)

        waterAuto = view.findViewById(R.id.radioWaterAuto)
        waterManual = view.findViewById(R.id.radioWaterManual)
        waterInputLayout = view.findViewById(R.id.waterInputLayout)
        waterEdit = view.findViewById(R.id.waterEdit)

        weightEdit = view.findViewById(R.id.weightEdit)
        dateCheckbox = view.findViewById(R.id.dateCheckbox)
        dateSelectorLayout = view.findViewById(R.id.dateSelectorLayout)
        dateSelectedText = view.findViewById(R.id.dateSelectedText)

        saveWaterBtn = view.findViewById(R.id.saveWaterBtn)
        saveWeightBtn = view.findViewById(R.id.saveWeightBtn)

        waterArrow = view.findViewById(R.id.waterArrow)
        weightArrow = view.findViewById(R.id.weightArrow)

        // ViewModel dal MainActivity
        recordViewModel = (activity as? MainActivity)?.recordViewModel
            ?: throw IllegalStateException("RecordViewModel non trovato!")

        goalViewModel = (activity as MainActivity).goalViewModel

        val missingWarning: TextView = view.findViewById(R.id.tvMissingBiometricsWarning)

        // Controlla se è presente almeno una misurazione biometrica
        recordViewModel.allRecords.observe(viewLifecycleOwner) { records ->
            val biometricRecords = records.filter { it.type == RecordType.BIOMETRIC }
            val hasBiometrics = biometricRecords.isNotEmpty()

            saveWeightBtn.isEnabled = hasBiometrics
            weightEdit.isEnabled = hasBiometrics
            dateCheckbox.isEnabled = hasBiometrics

            missingWarning.visibility = if (hasBiometrics) View.GONE else View.VISIBLE
        }

        // --- Toggle sezioni acqua/peso ---
        waterRow.setOnClickListener {
            toggleExpandable(waterExp, waterArrow, weightExp, weightArrow)
        }

        weightRow.setOnClickListener {
            toggleExpandable(weightExp, weightArrow, waterExp, waterArrow)
        }

        waterArrow.setOnClickListener {
            toggleExpandable(waterExp, waterArrow, weightExp, weightArrow)
        }

        weightArrow.setOnClickListener {
            toggleExpandable(weightExp, weightArrow, waterExp, weightArrow)
        }

        // Pulsante Salva Acqua
        saveWaterBtn.setOnClickListener {
            saveWaterGoal()
            updateWaterValue()
            waterExp.visibility = View.GONE
            waterArrow.setImageResource(R.drawable.baseline_arrow_right_24)

            Snackbar.make(view, "Obiettivo idrico salvato", Snackbar.LENGTH_SHORT).show()
        }

        // Pulsante Salva Peso
        saveWeightBtn.setOnClickListener {
            saveWeightGoal()
            updateWeightValue()
            weightExp.visibility = View.GONE
            weightArrow.setImageResource(R.drawable.baseline_arrow_right_24)

            Snackbar.make(view, "Obiettivo di peso salvato", Snackbar.LENGTH_SHORT).show()
        }

        // RadioButton acqua
        val waterFormulaText: TextView = view.findViewById(R.id.waterFormulaText)

        waterAuto.setOnCheckedChangeListener { _, isChecked ->
            if (loadingPrefs) return@setOnCheckedChangeListener

            // Mostra/nascondi input manuale e formula
            waterInputLayout.visibility = if (isChecked) View.GONE else View.VISIBLE
            waterFormulaText.visibility = if (isChecked) View.VISIBLE else View.GONE
            saveWaterBtn.visibility = if (!isChecked) View.VISIBLE else View.GONE

            if (isChecked) {
                // --- Calcolo automatico acqua ---
                val records = recordViewModel.allRecords.value ?: emptyList()
                val biometricRecord = records.filter { it.type == RecordType.BIOMETRIC }.maxByOrNull { it.date }

                if (biometricRecord != null) {
                    val lifestyle = requireContext().getSharedPreferences("profilePrefs", Context.MODE_PRIVATE)
                        .getString("lifestyle", "moderatamente attivo") ?: "moderatamente attivo"

                    val factor = when (lifestyle) {
                        "sedentario" -> 30
                        "leggermente attivo" -> 35
                        "attivo" -> 45
                        "molto attivo" -> 50
                        else -> 40
                    }

                    val liters = (biometricRecord.weight ?: 0f) * factor / 1000.0f
                    waterValueText.text = String.format("%.1f L", liters)

                    // Salvataggio immediato
                    val prefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)
                    prefs.edit()
                        .putFloat("waterTargetLiters", liters)
                        .putBoolean("waterAuto", true)
                        .apply()

                    Snackbar.make(view, "Obiettivo idrico calcolato automaticamente e salvato", Snackbar.LENGTH_SHORT).show()
                } else {
                    waterValueText.text = "-- L"
                    Snackbar.make(view, "Inserisci prima almeno una misurazione biometrica", Snackbar.LENGTH_SHORT).show()
                }
            } else {
                // Se l’utente seleziona manuale, aggiorna il TextView
                updateWaterValue()
            }
        }

        waterManual.setOnCheckedChangeListener { _, isChecked ->
            if (loadingPrefs) return@setOnCheckedChangeListener

            waterInputLayout.visibility = if (isChecked) View.VISIBLE else View.GONE
            waterFormulaText.visibility = if (isChecked) View.GONE else View.VISIBLE

            saveWaterBtn.visibility = if (isChecked) View.VISIBLE else View.GONE

            updateWaterValue()
        }

        // Checkbox data obiettivo peso
        dateCheckbox.setOnCheckedChangeListener { _, _ ->
            dateSelectorLayout.visibility = if (dateCheckbox.isChecked) View.VISIBLE else View.GONE
            saveWeightGoal()
        }

        dateSelectorLayout.setOnClickListener { openDatePicker() }

        // Carica preferenze
        loadGoals()

        // Aggiorna dinamicamente valori quando arrivano nuovi record biometrici
        recordViewModel.allRecords.observe(viewLifecycleOwner) { records ->
            val goal = goalViewModel.activeGoal.value

            // Se esiste un goal attivo ma senza peso iniziale, lo impostiamo
            if (goal != null && goal.initialWeight == null) {
                val latest = records
                    .filter { it.type == RecordType.BIOMETRIC }
                    .maxByOrNull { it.date }

                if (latest?.weight != null) {
                    goalViewModel.updateInitialWeightForActive(latest.weight)
                }
            }

            updateWaterValue()
            updateWeightValue()
        }

        updateWeightValue()
    }


    // Toggle sezioni
    private fun toggleExpandable(
        expandable: LinearLayout,
        arrow: ImageView,
        otherExpandable: LinearLayout,
        otherArrow: ImageView
    ) {
        val isVisible = expandable.visibility == View.VISIBLE

        if (isVisible) {
            expandable.visibility = View.GONE
            arrow.setImageResource(R.drawable.baseline_arrow_right_24)
        } else {
            expandable.visibility = View.VISIBLE
            arrow.setImageResource(R.drawable.baseline_arrow_drop_down_24)

            otherExpandable.visibility = View.GONE
            otherArrow.setImageResource(R.drawable.baseline_arrow_right_24)
        }
    }


    // Update valore obiettivo acqua
    private fun updateWaterValue() {

        // Caso MANUALE → prende direttamente l'input
        if (waterManual.isChecked) {
            val manual = waterEdit.text?.toString()?.toFloatOrNull() ?: 0f
            waterValueText.text = String.format("%.1f L", manual)
            return
        }

        // Caso AUTOMATICO → calcola in base a peso e stile di vita
        lifecycleScope.launch {
            val prefs = requireContext().getSharedPreferences("profilePrefs", Context.MODE_PRIVATE)
            val lifestyle = prefs.getString("lifestyle", "moderatamente attivo")!!

            val records = recordViewModel.allRecords.value ?: emptyList()

            val biometricRecord = records
                .filter { it.type == RecordType.BIOMETRIC }
                .maxByOrNull { it.date }

            if (biometricRecord == null) {
                waterValueText.text = "-- L"
                return@launch
            }

            val weight = biometricRecord.weight

            val factor = when (lifestyle) {
                "sedentario" -> 30
                "leggermente attivo" -> 35
                "attivo" -> 45
                "molto attivo" -> 50
                else -> 40
            }

            val liters = (weight ?: 0f) * factor / 1000.0
            waterValueText.text = String.format("%.1f L", liters)
        }
    }

    // Update valore obiettivo peso
    private fun updateWeightValue() {
        val prefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)
        val value = prefs.getString("weightTarget", null)

        weightValueText.text =
            if (!value.isNullOrEmpty()) "$value kg"
            else "-- kg"
    }


    // DatePicker
    private fun openDatePicker() {
        val cal = Calendar.getInstance()

        val dialog = DatePickerDialog(
            requireContext(),
            { _, y, m, d ->
                dateSelectedText.text = "$d/${m + 1}/$y"
                saveWeightGoal()
            },
            cal.get(Calendar.YEAR),
            cal.get(Calendar.MONTH),
            cal.get(Calendar.DAY_OF_MONTH)
        )

        dialog.show()
    }

    // Salvataggio obiettivo acqua
    private fun saveWaterGoal() {
        val manual = waterEdit.text?.toString()?.toFloatOrNull() ?: 0f

        val prefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)

        // Valore effettivo da salvare
        val waterValue = if (waterAuto.isChecked) {
            // Automatico → leggi il TextView dove viene calcolato
            waterValueText.text.toString().replace(" L", "").toFloatOrNull() ?: 0f
        } else {
            // Manuale → leggi l'input
            manual
        }

        prefs.edit()
            .putBoolean("waterAuto", waterAuto.isChecked)
            .putString("waterManual", manual.toString()) // serve per ricaricare l'input
            .putFloat("waterTargetLiters", waterValue)   // -> Diario Pasti
            .apply()
    }

    // Salvataggio obiettivo peso
    private fun saveWeightGoal() {
        val records = recordViewModel.allRecords.value ?: emptyList()
        val biometricRecords = records.filter { it.type == RecordType.BIOMETRIC }

        if (biometricRecords.isEmpty()) {
            Snackbar.make(requireView(), "Nessuna misurazione biometrica presente.", Snackbar.LENGTH_SHORT).show()
            return
        }

        // Target inserito dall’utente
        val target = weightEdit.text?.toString()?.toFloatOrNull()
        if (target == null) {
            Snackbar.make(requireView(), "Inserisci un peso valido", Snackbar.LENGTH_SHORT).show()
            return
        }

        // Eventuale data obiettivo
        val targetMillis = if (dateCheckbox.isChecked) {
            val parts = dateSelectedText.text.split("/")
            if (parts.size == 3) {
                val d = parts[0].toInt()
                val m = parts[1].toInt() - 1
                val y = parts[2].toInt()
                Calendar.getInstance().apply {
                    set(y, m, d, 0, 0, 0)
                    set(Calendar.MILLISECOND, 0)
                }.timeInMillis
            } else null
        } else null

        // PESO INIZIALE (quello più recente!)
        val latest = biometricRecords.maxByOrNull { it.date }
        val initial = latest?.weight ?: 0f
        val startGoalDate = latest?.date ?: System.currentTimeMillis() // timestamp del peso iniziale

        // Salva anche INITIAL WEIGHT nelle SharedPreferences
        val prefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)
        prefs.edit()
            .putString("weightTarget", target.toString())
            .putFloat("initialWeightAtGoal", initial)
            .putBoolean("useDate", dateCheckbox.isChecked)
            .putString("weightDate", dateSelectedText.text.toString())
            .putLong("startGoalDate", startGoalDate) // data di inizio percorso verso il nuovo peso obiettivo
            .apply()

        // Salva il goal nel ViewModel
        goalViewModel.saveWeightGoal(target, targetMillis, initial)

        Snackbar.make(requireView(), "Obiettivo di peso salvato", Snackbar.LENGTH_SHORT).show()
    }

    // Carica obiettivi salvati in SharedPreferences
    private fun loadGoals() {
        loadingPrefs = true

        val prefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)

        // --- ACQUA ---
        val isAuto = prefs.getBoolean("waterAuto", true)
        waterAuto.isChecked = isAuto
        waterManual.isChecked = !isAuto

        waterEdit.setText(prefs.getString("waterManual", "0"))

        waterInputLayout.visibility = if (waterManual.isChecked) View.VISIBLE else View.GONE
        saveWaterBtn.visibility = if (waterManual.isChecked) View.VISIBLE else View.GONE

        val waterFormulaText: TextView? = view?.findViewById(R.id.waterFormulaText)
        waterFormulaText?.visibility = if (waterManual.isChecked) View.GONE else View.VISIBLE

        // --- PESO ---
        weightEdit.setText(prefs.getString("weightTarget", ""))

        val useDate = prefs.getBoolean("useDate", false)
        dateCheckbox.isChecked = useDate
        dateSelectorLayout.visibility = if (useDate) View.VISIBLE else View.GONE

        dateSelectedText.text = prefs.getString("weightDate", "--")

        loadingPrefs = false
    }
}
