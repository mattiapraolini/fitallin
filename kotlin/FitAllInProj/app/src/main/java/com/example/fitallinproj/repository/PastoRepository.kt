package com.example.fitallinproj.repository

import androidx.lifecycle.LiveData
import com.example.fitallinproj.dao.PastoDao
import com.example.fitallinproj.entity.Pasto
import com.example.fitallinproj.model.PastoSuggerimento

class PastoRepository(private val pastoDao: PastoDao){

    // Recupero i suggerimenti dei pasti preferiti
    fun getPreferitiUnici() : LiveData<List<PastoSuggerimento>> = pastoDao.getPreferitiUnici()

    // Recupero i suggerimenti dei pasti frequenti
    fun getFrequentiUnici() : LiveData<List<PastoSuggerimento>> = pastoDao.getFrequentiUnici()


    // Recupero i suggerimenti dei pasti recenti
    fun getSuggerimentiRecenti(): LiveData<List<PastoSuggerimento>> = pastoDao.getSuggerimentiRecenti()

    fun getPastiByData(data: String): LiveData<List<Pasto>> {
        return pastoDao.getPastiByData(data)
    }

    // Inserimento Pasto
    suspend fun inserisciPasto(pasto: Pasto)
    {
        pastoDao.inserisciPasto(pasto)
    }

    // Aggiorna Preferito
    suspend fun aggiornaPreferito(descrizione: String, preferito: Boolean) {
        pastoDao.aggiornaPreferito(descrizione, preferito)
    }

    // Recupero Kcal
    suspend fun getKcalTotaliByData(data: String): Int {
        return pastoDao.getKcalTotaliByData(data) ?: 0
    }


    // Recupero Carboidrati
    suspend fun getCarboidratiTotaliByData(data: String): Double {
        return pastoDao.getCarboidratiTotaliByData(data) ?:0.0
    }


    // Recupero Proteine
    suspend fun getProteineTotaliByData(data: String): Double {
        return pastoDao.getProteineTotaliByData(data) ?:0.0
    }

    // Recupero Grassi
    suspend fun getGrassiTotaliByData(data: String): Double {
        return pastoDao.getGrassiTotaliByData(data) ?:0.0
    }

    suspend fun getKcalByDataAndTipo(data: String, tipo: String): Int {
        return pastoDao.getKcalByDataAndTipo(data, tipo) ?:0
    }

    suspend fun getPastoByDescrizione(descrizione: String): Pasto? {
        return pastoDao.getPastoByDescrizione(descrizione)

    }

    suspend fun cancellaPasti(ids: List<Int>) {
        pastoDao.cancellaPasti(ids)
    }


}