package com.example.fitallinproj.viewmodel
import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.MutableLiveData
import androidx.lifecycle.viewModelScope
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.AcquaEntity
import com.example.fitallinproj.repository.AcquaRepository
import kotlinx.coroutines.launch


class AcquaViewModel(application: Application) : AndroidViewModel(application) {

    private val repository: AcquaRepository

    // Live Data per osservare la quantità giornaliera di acqua
    private val _quantitaGiornaliera = MutableLiveData<Double>()



    init {
        val acquaDao = AppDatabase.getInstance(application).acquaDao()
        repository = AcquaRepository(acquaDao)

    }


    // Funzione per ottenere la quantità giornaliera di acqua
    fun getAcquaByData(data: String, onResult: (Double) -> Unit = {}) {
        viewModelScope.launch {
            val quantita = repository.getAcquaByData(data) ?: 0.0
            _quantitaGiornaliera.postValue(quantita)
            onResult(quantita)
        }
    }



    // Funzione per aggiungere acqua
    fun aggiungiAcqua(data: String, totale: Double){
        viewModelScope.launch{
            // Inserisci il totale nel DB (sovrascrive se già presente)
            repository.insert(AcquaEntity(data = data, quantita = totale))
            // Aggiorna la LiveData
            _quantitaGiornaliera.postValue(totale)

        }
    }


}
