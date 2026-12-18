package com.example.fitallinproj.viewmodel

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.LiveData
import androidx.lifecycle.viewModelScope
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.Pasto
import com.example.fitallinproj.model.PastoSuggerimento
import com.example.fitallinproj.repository.PastoRepository
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext


class PastoViewModel(application: Application) : AndroidViewModel(application) {

    private val repository: PastoRepository
    val suggerimentiRecenti: LiveData<List<PastoSuggerimento>>
    val preferitiUnici: LiveData<List<PastoSuggerimento>>
    val frequentiUnici: LiveData<List<PastoSuggerimento>>

    init {
        val pastoDao = AppDatabase.getInstance(application).pastoDao()
        repository = PastoRepository(pastoDao)


        // LiveData di suggerimenti recenti
        suggerimentiRecenti = repository.getSuggerimentiRecenti()

        // LiveData di suggerimenti preferiti
        preferitiUnici = repository.getPreferitiUnici()
        frequentiUnici = repository.getFrequentiUnici()

    }

    //  INSERIMENTO
    fun inserisciPasto(pasto: Pasto) {
        viewModelScope.launch {
            repository.inserisciPasto(pasto)
        }
    }


    fun aggiornaPreferito(descrizione: String, preferito: Boolean) {
        viewModelScope.launch {
            repository.aggiornaPreferito(descrizione, preferito)
        }
    }


    fun getPastiByData(data: String): LiveData<List<Pasto>> {
        return repository.getPastiByData(data)
    }

    // Cancella più pasti
    fun cancellaPasti(ids: List<Int>) {
        viewModelScope.launch {
            repository.cancellaPasti(ids)
        }
    }

    // TOTALI GIORNALIERI (per NutritionFragment)
    suspend fun getKcalTotaliByData(data: String): Int {
        return withContext(Dispatchers.IO){
            repository.getKcalTotaliByData(data)}}

    suspend fun getCarboidratiTotaliByData(data: String): Double{
        return withContext(Dispatchers.IO) { repository.getCarboidratiTotaliByData(data) }
    }

    suspend fun getProteineTotaliByData(data: String): Double {
        return withContext(Dispatchers.IO) { repository.getProteineTotaliByData(data) }
    }

    suspend fun getGrassiTotaliByData(data: String): Double {
        return withContext(Dispatchers.IO) { repository.getGrassiTotaliByData(data) }
    }

    suspend fun getKcalByDataAndTipo(data: String, tipo: String): Int {
        return withContext(Dispatchers.IO) { repository.getKcalByDataAndTipo(data, tipo) }
    }

    suspend fun getPastoCompleto(descrizione: String): Pasto? {
        return withContext(Dispatchers.IO) { repository.getPastoByDescrizione(descrizione) }
    }

}