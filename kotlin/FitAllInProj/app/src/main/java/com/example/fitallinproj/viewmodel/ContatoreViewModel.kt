package com.example.fitallinproj.viewmodel

import androidx.lifecycle.LiveData
import androidx.lifecycle.MutableLiveData
import androidx.lifecycle.ViewModel

class ContatoreViewModel : ViewModel() {
    private val _contatore = MutableLiveData(0)
    val contatore: LiveData<Int> get() = _contatore

    fun incrementa() {
        _contatore.value = (_contatore.value ?: 0) + 1
    }

    fun reset() {
        _contatore.value = 0
    }
}