package com.example.fitallinproj.fragments.nutrition

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.SearchView
import androidx.fragment.app.Fragment
import androidx.fragment.app.activityViewModels
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import androidx.recyclerview.widget.LinearLayoutManager
import com.example.fitallinproj.R
import com.example.fitallinproj.adapter.PastoAdapter
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.databinding.RicercaPastiBinding
import com.example.fitallinproj.viewmodel.ContatoreViewModel
import com.example.fitallinproj.viewmodel.GiornoViewModel
import com.example.fitallinproj.entity.Pasto
import com.example.fitallinproj.model.PastoSuggerimento
import com.example.fitallinproj.viewmodel.PastoViewModel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.LocalDate
import com.example.fitallinproj.model.Alimento
import com.example.fitallinproj.model.Sezione
import com.example.fitallinproj.helpers.MacroCalculation
import com.google.gson.Gson

class RicercaPasti : Fragment() {

    private var _binding: RicercaPastiBinding? = null
    private val binding get() = _binding!!

    private lateinit var adapter: PastoAdapter
    private val pastoViewModel: PastoViewModel by activityViewModels()

    private val giornoVM: GiornoViewModel by activityViewModels()

    private fun List<PastoSuggerimento>.toEntityList() = map {
        Pasto(
            id = 0,
            descrizione = it.descrizione,
            calorie = it.calorie,
            data = it.ultimaData,
            tipo = "",
            carboidrati = 0.0,
            proteine = 0.0,
            grassi = 0.0,
            preferito = it.preferito,
            frequenza = it.frequenza
        )

    }


    private val contatoreVM: ContatoreViewModel by activityViewModels() // contatore sessione
    private lateinit var db: AppDatabase
    private var foodsMap: Map<String, Alimento> = emptyMap()



    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = RicercaPastiBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        db = AppDatabase.Companion.getInstance(requireContext())
        loadAllFoods()

        // Recupera il tipo di pasto passato da Nutrition Fragment
        val tipoPasto = arguments?.getString("tipoPasto") ?: "Generico"

        // Imposto il titolo nel textview
        binding.tipoPastotextView.text = tipoPasto

        contatoreVM.contatore.observe(viewLifecycleOwner) { valore ->
            binding.txtContatoreScelte.text = "Inseriti: $valore"
        }

        // Adapter Unico per FREQUENTI, RECENTI, PREFERITI e DIETA
        adapter = PastoAdapter(
            listaPasti = emptyList(),
            onItemClick = { pasto ->
                lifecycleScope.launch {
                    // Controlliamo se siamo nella categoria DIETA
                    if (adapter.getCategoria() == PastoAdapter.Categoria.DIETA) {
                        // Creiamo direttamente il nuovo pasto da inserire senza cercare nel DB
                        val nuovoDaDieta = pasto.copy(
                            id = 0, // Nuovo ID autogenerato
                            data = giornoVM.giornoSelezionato.value?.toString() ?: LocalDate.now().toString(),
                            tipo = tipoPasto, // Usa il tipo pasto della schermata (es. Colazione)
                            frequenza = 1
                        )
                        pastoViewModel.inserisciPasto(nuovoDaDieta)
                        contatoreVM.incrementa()

                    } else {
                        // CASO STANDARD (Frequenti/Recenti/Preferiti)
                        // Cerchiamo i dettagli completi nel DB
                        val completo = pastoViewModel.getPastoCompleto(pasto.descrizione)
                        completo?.let {
                            val nuovo = it.copy(
                                id = 0,
                                data = giornoVM.giornoSelezionato.value?.toString() ?: LocalDate.now().toString(),
                                tipo = tipoPasto,
                            )
                            pastoViewModel.inserisciPasto(nuovo)
                            contatoreVM.incrementa()
                        }
                    }
                }
            },
            onHeartClick = { pasto, nuovoStato ->
                pastoViewModel.aggiornaPreferito(pasto.descrizione, nuovoStato)
            },
            isRiepilogo = false
        )



        binding.recyclerViewPasti.layoutManager = LinearLayoutManager(requireContext())
        binding.recyclerViewPasti.adapter = adapter


        // osservatori unici
        pastoViewModel.frequentiUnici.observe(viewLifecycleOwner){ listaSug ->
            if(adapter.getCategoria() == PastoAdapter.Categoria.FREQUENTI) {
                adapter.aggiornaLista(listaSug.toEntityList())
                (adapter.filter as? android.widget.Filter)?.filter(binding.searchViewPasti.query)
            }
        }

        pastoViewModel.suggerimentiRecenti.observe(viewLifecycleOwner){ listaSug ->
            if(adapter.getCategoria() == PastoAdapter.Categoria.RECENTI) {
                adapter.aggiornaLista(listaSug.toEntityList())
                (adapter.filter as? android.widget.Filter)?.filter(binding.searchViewPasti.query)
            }
        }

        pastoViewModel.preferitiUnici.observe(viewLifecycleOwner) { listaSug ->
            if (adapter.getCategoria() == PastoAdapter.Categoria.PREFERITI) {
                adapter.aggiornaLista(listaSug.toEntityList())
            (adapter.filter as? android.widget.Filter)?.filter(binding.searchViewPasti.query)
            }
        }




        // SearchView per filtrare testo e categoria
        binding.searchViewPasti.setOnQueryTextListener(object : SearchView.OnQueryTextListener {
            override fun onQueryTextSubmit(query: String?): Boolean {
                adapter.filter?.filter(query)
                return true
            }
            override fun onQueryTextChange(newText: String?): Boolean {
                adapter.filter?.filter(newText)
                return true
            }
        })


        // Helper function per mostrare subito la lista corretta quando clicchi
        fun showFrequenti() {
            adapter.setCategoria(PastoAdapter.Categoria.FREQUENTI)
            val listaSug = pastoViewModel.frequentiUnici.value ?: emptyList()
            adapter.aggiornaLista(listaSug.toEntityList())
            adapter.filter?.filter(binding.searchViewPasti.query)
        }


        fun showRecenti(){
            adapter.setCategoria(PastoAdapter.Categoria.RECENTI)
            val listaSug = pastoViewModel.suggerimentiRecenti.value ?: emptyList()
            adapter.aggiornaLista(listaSug.toEntityList())
            adapter.filter?.filter(binding.searchViewPasti.query)
        }

        fun showPreferiti(){
            adapter.setCategoria(PastoAdapter.Categoria.PREFERITI)
            val listaSug = pastoViewModel.preferitiUnici.value ?: emptyList()
            adapter.aggiornaLista(listaSug.toEntityList())
            adapter.filter?.filter(binding.searchViewPasti.query)
        }


        // Collego i PULSANTI FREQUENTI, RECENTI, PREFERITI
        binding.btnFrequenti.setOnClickListener { showFrequenti()}

        binding.btnRecenti.setOnClickListener {showRecenti()}

        binding.btnPreferiti.setOnClickListener { showPreferiti()}

        binding.btnDieta.setOnClickListener { adapter.setCategoria(PastoAdapter.Categoria.DIETA)
            mostraListaDieta(tipoPasto)
        }




        // Navigazione al fragment registrazione_pasti
        binding.btnPasto.setOnClickListener {
            val bundle = Bundle().apply {putString("tipoPasto", tipoPasto)}
            findNavController().navigate(R.id.action_ricercaPasti_to_registrazionePasti, bundle)

        }

        // Bottone Fine -> segnala a NutritionFragment di aggiornare le progressbar
        binding.btnFine.setOnClickListener {
            findNavController().previousBackStackEntry
                ?.savedStateHandle
                ?.set("refresh", true)
            findNavController().popBackStack()
        }

        // Avvia la schermata sui Frequenti
        showFrequenti()


    }

    private fun mostraListaDieta(tipoPastoCorrente: String) {
        val giorno = giornoVM.giornoSelezionato.value ?: LocalDate.now()
        val giorniSettimana = listOf("Lunedì", "Martedì", "Mercoledì", "Giovedì", "Venerdì", "Sabato", "Domenica")
        val dayIndex = giorno.dayOfWeek.value - 1
        val giornoNome = giorniSettimana.getOrElse(dayIndex) { "Lunedì" }

        lifecycleScope.launch(Dispatchers.IO) {

            val listaDietaRaw = if (tipoPastoCorrente.contains("Spuntino", true)) {
                db.dietDao().getFoodsForMeal(giornoNome, "Spuntino")
            } else {
                db.dietDao().getFoodsForMeal(giornoNome, tipoPastoCorrente)
            }


            val listaEntity = listaDietaRaw.map { food ->
                val qty = food.foodQuantity?.toDoubleOrNull() ?: 0.0
                val unit = food.unit ?: "g"


                val macros = MacroCalculation.calculateNutrition(
                    foodName = food.foodName,
                    quantity = qty,
                    unit = unit,
                    lookup = foodsMap
                )


                val prefix = if (food.mealType == "Spuntino") food.snackName else food.mealType
                val displayDesc = "$prefix – ${food.foodName} (${food.foodQuantity} $unit)"

                Pasto(
                    id = 0,
                    descrizione = displayDesc,
                    calorie = macros["kcal"]?.toInt() ?: 0,
                    carboidrati = macros["carboidrati"] ?: 0.0,
                    proteine = macros["proteine"] ?: 0.0,
                    grassi = macros["grassi"] ?: 0.0,
                    data = giorno.toString(),
                    tipo = tipoPastoCorrente,
                    preferito = false,
                    frequenza = 1
                )
            }


            withContext(Dispatchers.Main) {
                adapter.aggiornaLista(listaEntity)
                adapter.filter?.filter(binding.searchViewPasti.query)
            }
        }
    }


    // funzione che legge e carica gli alimenti nel dizionario dal file json
    private fun loadAllFoods() {
        try {
            val jsonString = requireContext().assets.open("aliments.json")
                .bufferedReader()
                .use { it.readText() }

            val sezioni = Gson().fromJson(jsonString, Array<Sezione>::class.java).toList()
            val allFoodsList = sezioni.flatMap { it.alimenti }
            foodsMap = allFoodsList.associateBy { it.nome }

        } catch (e: Exception) {
            e.printStackTrace()
            foodsMap = emptyMap()
        }
    }



    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}
