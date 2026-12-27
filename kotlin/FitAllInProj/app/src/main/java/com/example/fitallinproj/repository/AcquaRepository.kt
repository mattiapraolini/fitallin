package com.example.fitallinproj.repository

import com.example.fitallinproj.dao.AcquaDao
import com.example.fitallinproj.entity.AcquaEntity


class AcquaRepository(private val acquaDao: AcquaDao) {


    suspend fun insert(acqua: AcquaEntity) {
        acquaDao.insert(acqua)
    }

    suspend fun getAcquaByData(data: String): Double {
        return acquaDao.getAcquaByData(data) ?: 0.0
    }


}
