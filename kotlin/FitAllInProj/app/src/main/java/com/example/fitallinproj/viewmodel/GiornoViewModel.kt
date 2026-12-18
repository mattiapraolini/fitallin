package com.example.fitallinproj.viewmodel

import android.os.Build
import androidx.annotation.RequiresApi
import androidx.lifecycle.LiveData
import androidx.lifecycle.MutableLiveData
import androidx.lifecycle.ViewModel
import java.time.LocalDate

class GiornoViewModel : ViewModel() {
    @RequiresApi(Build.VERSION_CODES.O)
    private val _giornoSelezionato = MutableLiveData<LocalDate>(LocalDate.now())
    @RequiresApi(Build.VERSION_CODES.O)
    val giornoSelezionato: LiveData<LocalDate> = _giornoSelezionato

    @RequiresApi(Build.VERSION_CODES.O)
    fun setGiorno(data: LocalDate) {_giornoSelezionato.value = data}

}