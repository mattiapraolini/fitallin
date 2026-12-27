package com.example.fitallinproj.fragments.nutrition

import android.app.AlertDialog
import android.app.DatePickerDialog
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.text.InputType
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.Toast
import androidx.core.content.ContextCompat
import androidx.fragment.app.Fragment
import androidx.fragment.app.activityViewModels
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import com.example.fitallinproj.MainActivity
import com.example.fitallinproj.R
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.databinding.FragmentDiarioPastiBinding
import com.example.fitallinproj.entity.RecordType
import com.example.fitallinproj.util.KcalProgressMode
import com.example.fitallinproj.util.NutritionProgressColor
import com.example.fitallinproj.viewmodel.AcquaViewModel
import com.example.fitallinproj.viewmodel.ContatoreViewModel
import com.example.fitallinproj.viewmodel.PastoViewModel
import kotlinx.coroutines.launch
import java.time.LocalDate
import kotlin.getValue
import com.example.fitallinproj.viewmodel.GiornoViewModel
import com.example.fitallinproj.viewmodel.RecordViewModel
import java.time.format.DateTimeFormatter
import kotlin.math.roundToInt
import com.example.fitallinproj.helpers.TdeeCalculation
import com.example.fitallinproj.helpers.computeDailyMet
import kotlinx.coroutines.Dispatchers


class DiarioPastiFragment : Fragment() {
    private var _binding: FragmentDiarioPastiBinding? = null
    private val binding get() = _binding!!

    private lateinit var pastoVM: PastoViewModel
    private lateinit var acquaVM: AcquaViewModel

    // Contatore
    private val contatoreVM: ContatoreViewModel by activityViewModels()

    // ViewModel condiviso per la data globale
    private val giornoVM: GiornoViewModel by activityViewModels()
    private lateinit var recordViewModel: RecordViewModel

    // Valori metabolici (poi presi da StatsFragment)
    private var bmr: Int = 0
    private var tdee: Int = 0
    private val prefsName = "profilePrefs"


    // Obiettivi nutrizionali (personalizzabili dalla sezione utente)
    private var obiettivoKcal = 2000
    private var obiettivoCarbo = 250
    private var obiettivoProteine = 120
    private var obiettivoGrassi = 70

    // Obiettivi pasti (modificabili in base alla sezione utente)
    private var obiettivoColazione = 570
    private var obiettivoPranzo = 770
    private var obiettivoCena = 475
    private var obiettivoSpuntino = 95


    // data per il calendario
    private var dataSelezionata: LocalDate = LocalDate.now()

    // acqua
    private var acquaBevuta = 0.0
    private var grandezzaBicchiere = 0.25 // valore di default in litri
    private var obiettivoAcqua = 2.0 // valore di default in litri

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        _binding= FragmentDiarioPastiBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        caricaObiettivoAcqua()

        pastoVM = ViewModelProvider(this)[PastoViewModel::class.java]
        acquaVM = ViewModelProvider(this)[AcquaViewModel::class.java]
        recordViewModel = (activity as MainActivity).recordViewModel

        recordViewModel.allRecords.observe(viewLifecycleOwner) { records ->
            val biometric = records
                .filter{it.type == RecordType.BIOMETRIC }
                .maxByOrNull { it.date }

            if(biometric != null) {
                // SharedPreferences per i dati generali del profilo
                val profilePrefs =
                    requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)
                val gender = profilePrefs.getString("gender", "Maschio") ?: "Maschio"
                val age = profilePrefs.getInt("age", 25)
                val lifestyle = profilePrefs.getString("lifestyle", "Moderatamente attivo")
                val biometricLatest = records
                    .filter { it.type == RecordType.BIOMETRIC }
                    .maxByOrNull { it.date }

                val peso = biometricLatest?.weight ?: 70f

                // CARICO DATI SESSIONS
                viewLifecycleOwner.lifecycleScope.launch(Dispatchers.IO) {
                    val db = AppDatabase.getInstance(requireContext())
                    val summary = db.exerciseSessionDao().getDailySummary(dataSelezionata)
                    val stats = computeDailyMet(db, dataSelezionata)

                    val totalMs = summary.workMs + summary.recoveryMs


                    // Valore numerico in ORE per i calcoli
                    val durataOreDouble = totalMs / 1000.0 / 60.0 / 60.0

                    // Stringhe SOLO per la UI, con Locale italiano (usa la virgola)

                    val met = stats.weightedMet

                    // Calorie bruciate: qui usiamo il double, NON la stringa
                    val calorieBruciate = peso.toDouble() * met * durataOreDouble

                    val result = TdeeCalculation.calculate(
                        gender = gender,
                        age = age,
                        weightKg = biometric.weight ?: 0f,
                        heightCm = biometric.height ?: 0f,
                        lifestyle = lifestyle ?: "Moderatamente attivo",
                        caloriesBurned = calorieBruciate
                    )
                    launch(Dispatchers.Main) {
                        bmr = result.first
                        tdee = result.second

                        obiettivoKcal = tdee
                        aggiornaProgressDaTdee()
                        aggiornaDati(dataSelezionata)
                    }

                }

            }
        }

        // Valore "dimensione bicchiere"(aggiunta ogni click)
        val prefs = requireContext()
            .getSharedPreferences("impostazioni", Context.MODE_PRIVATE)
        grandezzaBicchiere = prefs.getFloat("grandezza_bicchiere", 0.25f).toDouble()


        // Rimozione acqua
        var rimuoviModalita = false

        // Osserva sempre la data globale e aggiorna UI quando cambia
        giornoVM.giornoSelezionato.observe(viewLifecycleOwner) { data ->

            aggiornaDati(data)
        }

        // Azione del textView -> navigazione verso RiepilogoGiornaliero
        binding.textRiepilogo.setOnClickListener {
            findNavController().navigate(R.id.action_diarioPastiFragment_to_riepilogoGiornalieroFragment)
        }



        // Azione dei bottoni (+) -> navigazione verso ricercaPasti
        binding.btnColazione.setOnClickListener {
            val bundle = Bundle().apply { putString("tipoPasto" ,"Colazione") }
            contatoreVM.reset()
            findNavController().navigate(R.id.action_diarioPastiFragment_to_ricercaPasti , bundle)
        }
        binding.btnPranzo.setOnClickListener {
            val bundle = Bundle().apply { putString("tipoPasto" ,"Pranzo") }
            contatoreVM.reset()
            findNavController().navigate(R.id.action_diarioPastiFragment_to_ricercaPasti, bundle)

        }
        binding.btnCena.setOnClickListener {
            val bundle = Bundle().apply { putString("tipoPasto" ,"Cena") }
            contatoreVM.reset()
            findNavController().navigate(R.id.action_diarioPastiFragment_to_ricercaPasti, bundle)
        }
        binding.btnSpuntino.setOnClickListener {
            val bundle = Bundle().apply { putString("tipoPasto" ,"Spuntino") }
            contatoreVM.reset()
            findNavController().navigate(R.id.action_diarioPastiFragment_to_ricercaPasti, bundle)

        }


        // Calendario
        binding.btnCalendario.setOnClickListener {
            val oggi = LocalDate.now()
            DatePickerDialog(
                requireContext(),
                { _, year, month, day ->
                    // Salva la data scelta
                    val nuovaData = LocalDate.of(year, month + 1, day)
                    dataSelezionata = nuovaData
                    giornoVM.setGiorno(nuovaData)


                },
                oggi.year,
                oggi.monthValue - 1,
                oggi.dayOfMonth
            ).show()
        }

        // Recupero i dati dal DB e aggiorno la UI
        aggiornaDati(dataSelezionata)

        // Osserva se c'è un refresh richiesto da RicercaPasti
        findNavController().currentBackStackEntry
            ?.savedStateHandle
            ?.getLiveData<Boolean>("refresh")
            ?.observe(viewLifecycleOwner) {
                refresh ->
                if (refresh == true){
                    aggiornaDati(dataSelezionata) // aggiorna le progress bar
                    findNavController().currentBackStackEntry
                        ?.savedStateHandle
                        ?.set("refresh", false) // reset
                }
            }

        // Click pulsante acqua +/-
        binding.btnWater.setOnClickListener {
            if (!rimuoviModalita) {
                // Aggiungi acqua
                val primaAcqua = acquaBevuta
                acquaBevuta += grandezzaBicchiere
                acquaVM.aggiungiAcqua(dataSelezionata.toString(), acquaBevuta)
                aggiornaProgressBarAcqua()
                aggiornaAnimazioneAcqua()

                // Mostra toast se superato o raggiunto obiettivo
                if (primaAcqua < obiettivoAcqua && acquaBevuta >= obiettivoAcqua) {
                    Toast.makeText(requireContext(), "Hai raggiunto l'obiettivo giornaliero.", Toast.LENGTH_SHORT).show()
                }
            }
            else {
                // Modalità rimozione (-)
                if (acquaBevuta > 0) {
                    acquaBevuta -= grandezzaBicchiere
                    if (acquaBevuta < 0) acquaBevuta = 0.0
                    acquaVM.aggiungiAcqua(dataSelezionata.toString(), acquaBevuta)
                    aggiornaProgressBarAcqua()
                    aggiornaAnimazioneAcqua()
                } else {
                    Toast.makeText(requireContext(), "Nessuna quantità di acqua da togliere", Toast.LENGTH_SHORT).show()
                }
            }
        }

        binding.btnWater.setOnLongClickListener {
            val vibrator = requireContext().getSystemService(Context.VIBRATOR_SERVICE) as android.os.Vibrator
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createOneShot(100, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                vibrator.vibrate(100) // vibra per 100 ms (deprecato -> API 26)
            }


            rimuoviModalita = !rimuoviModalita
            if (rimuoviModalita) {
                binding.btnWater.setImageResource(R.drawable.baseline_remove_24)
            }
            else{
                binding.btnWater.setImageResource(R.drawable.baseline_add_circle_24)
            }
            true


        }

        // Click pulsante opzioni acqua (obiettivo e bicchiere)
        binding.btnOpzioniAcqua.setOnClickListener {
            val layout = LinearLayout(requireContext()).apply {
                orientation = LinearLayout.VERTICAL
                setPadding(50, 20, 50, 10)
            }

            val inputBicchiere = EditText(requireContext()).apply {
                inputType = InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
                hint = "Grandezza bicchiere (es. 0.25)"
            }

            layout.addView(inputBicchiere)

            AlertDialog.Builder(requireContext())
                .setTitle("Imposta grandezza bicchiere")
                .setView(layout)
                .setPositiveButton("Salva") { _, _ ->
                    val nuovaGrandezza = inputBicchiere.text.toString().toDoubleOrNull()

                    if (nuovaGrandezza != null && nuovaGrandezza > 0) {

                        val prefs = requireContext()
                            .getSharedPreferences("impostazioni", Context.MODE_PRIVATE)

                        prefs.edit()
                            .putFloat("grandezza_bicchiere", nuovaGrandezza.toFloat())
                            .apply()

                        grandezzaBicchiere = nuovaGrandezza

                        Toast.makeText(
                            requireContext(),
                            "Grandezza bicchiere aggiornata: $nuovaGrandezza L",
                            Toast.LENGTH_SHORT
                        ).show()
                    } else {
                        Toast.makeText(requireContext(), "Valore non valido", Toast.LENGTH_SHORT).show()
                    }
                }
                .setNegativeButton("Annulla", null)
                .show()
        }

    }

    private fun aggiornaDati(data: LocalDate = LocalDate.now()){
        val dataString = data.toString() // esempio formato "2025-09-09"

        viewLifecycleOwner.lifecycleScope.launch {

            val kcal = pastoVM.getKcalTotaliByData(dataString)
            val carb = pastoVM.getCarboidratiTotaliByData(dataString)
            val proteine = pastoVM.getProteineTotaliByData(dataString)
            val grassi = pastoVM.getGrassiTotaliByData(dataString)

            val colazioneKcal = pastoVM.getKcalByDataAndTipo(dataString, "Colazione")
            val pranzoKcal = pastoVM.getKcalByDataAndTipo(dataString, "Pranzo")
            val cenaKcal = pastoVM.getKcalByDataAndTipo(dataString, "Cena")
            val spuntinoKcal = pastoVM.getKcalByDataAndTipo(dataString, "Spuntino")



            aggiornaProgressBarPasti(
                totalKcal = kcal,
                carb = carb,
                proteine = proteine,
                grassi = grassi,
                colazioneKcal = colazioneKcal,
                pranzoKcal = pranzoKcal,
                cenaKcal = cenaKcal,
                spuntinoKcal = spuntinoKcal
            )

            // Aggiorna la progress bar dell'acqua
            acquaVM.getAcquaByData(dataString) { totale ->
                acquaBevuta = totale
                aggiornaProgressBarAcqua()
                aggiornaAnimazioneAcqua()
            }



            // Aggiorna la textview con la data selezionata
            val formatter = DateTimeFormatter.ofPattern("dd/MM/yyyy")
            binding.textDataCorrente.text = data.format(formatter)
        }

    }

    private fun caricaObiettivoAcqua() {
        // Valore "obiettivo idrico"(da raggiungere al giorno: grandezza progress bar)
        val goalsPrefs = requireContext()
            .getSharedPreferences("goalsPrefs", Context.MODE_PRIVATE)
        obiettivoAcqua = goalsPrefs.getFloat("waterTargetLiters", 2.0f).toDouble()
        aggiornaProgressBarAcqua()
        aggiornaAnimazioneAcqua()
    }

    // Aggiorno i valori delle progressbar
    private fun aggiornaProgressBarPasti(
        totalKcal: Int,
        carb: Double,
        proteine: Double,
        grassi: Double,
        colazioneKcal: Int,
        pranzoKcal: Int,
        cenaKcal: Int,
        spuntinoKcal: Int

    ) {
        // Barra principale (totale kcal)
        binding.progressBarTotale.progress = totalKcal
        binding.progressBarTotale.max = maxOf(obiettivoKcal, 2000)
        binding.textKcalTotale.text = totalKcal.toString()
        binding.kcalTarget.text = "/$obiettivoKcal kcal"
        binding.kcalTarget.setTextColor(ContextCompat.getColor(requireContext(), R.color.textSecondary))

        // Sicurezza: valori metabolici non ancora pronti
        val safeBmr = if (bmr > 0) bmr else 1500
        val safeTdee = if (tdee > 0) tdee else obiettivoKcal

        //colorazione modalità a più colori(TDEE)
        val color = NutritionProgressColor.getKcalProgressColor(
            context = requireContext(),
            kcalTotali = totalKcal,
            bmr = safeBmr,
            tdee = safeTdee,
            mode = KcalProgressMode.TDEE_RANGE
        )
        binding.progressBarTotale.progressTintList =
            android.content.res.ColorStateList.valueOf(color)

        // Barre pasti (senza limite massimo rigido)
        binding.progressBarColazione.max = obiettivoColazione // metto l’obiettivo totale come riferimento
        binding.progressBarColazione.progress = colazioneKcal
        binding.valoreColazione.text = "$colazioneKcal / $obiettivoColazione kcal"

        binding.progressBarPranzo.max = obiettivoPranzo
        binding.progressBarPranzo.progress = pranzoKcal
        binding.valorePranzo.text = "$pranzoKcal / $obiettivoPranzo kcal"


        binding.progressBarCena.max = obiettivoCena
        binding.progressBarCena.progress = cenaKcal
        binding.valoreCena.text = "$cenaKcal / $obiettivoCena kcal"

        binding.progressBarSpuntino.max = obiettivoSpuntino
        binding.progressBarSpuntino.progress = spuntinoKcal
        binding.valoreSpuntino.text = "$spuntinoKcal / $obiettivoSpuntino kcal"

        // Barre macronutrienti
        binding.carbsProgress.max = obiettivoCarbo
        binding.carbsProgress.progress = carb.roundToInt()
        binding.carbsValue.text = String.format("%.3f / %d g", carb, obiettivoCarbo)

        binding.proteinProgress.max = obiettivoProteine
        binding.proteinProgress.progress = proteine.roundToInt()
        binding.proteinValue.text = String.format("%.3f / %d g", proteine, obiettivoProteine)

        binding.fatProgress.max = obiettivoGrassi
        binding.fatProgress.progress = grassi.roundToInt()
        binding.fatValue.text = String.format("%.3f / %d g", grassi, obiettivoGrassi)

    }


    // Progress bar Acqua
    private fun aggiornaProgressBarAcqua() {
        val progressAcqua = (acquaBevuta / obiettivoAcqua * 100).toInt()
        binding.progressBarWater.max = 100
        binding.progressBarWater.progress = progressAcqua
        binding.valoreAcqua.text = String.format("%.2f / %.2f L", acquaBevuta, obiettivoAcqua)
    }

    // Aggiornamento animazione
    private fun aggiornaAnimazioneAcqua() {
        val progress = (acquaBevuta / obiettivoAcqua * 100).toFloat()
        binding.lottieAcqua.setMinAndMaxProgress(0f, progress)
        binding.lottieAcqua.playAnimation()
    }

    private fun aggiornaProgressDaTdee() {
        obiettivoColazione = (obiettivoKcal * 0.20).toInt()
        obiettivoPranzo = (obiettivoKcal * 0.40).toInt()
        obiettivoCena = (obiettivoKcal * 0.30).toInt()
        obiettivoSpuntino = (obiettivoKcal * 0.10).toInt()

        val percentCarbo = 0.50
        val percentProtein = 0.25
        val percentGrassi = 0.25

        obiettivoCarbo = ((obiettivoKcal * percentCarbo)/ 4).toInt()
        obiettivoProteine = ((obiettivoKcal * percentProtein)/ 4).toInt()
        obiettivoGrassi = ((obiettivoKcal * percentGrassi)/ 9).toInt()
    }

    // Obiettivo acqua viene aggiornato live
    override fun onResume() {
        super.onResume()
        caricaObiettivoAcqua()
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}
