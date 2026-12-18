package com.example.fitallinproj.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction
import com.example.fitallinproj.entity.UserPrefs

@Dao
interface UserDao {
    @Query("SELECT * FROM user_prefs LIMIT 1")
    suspend fun getPrefs(): UserPrefs?

    @Insert(onConflict = OnConflictStrategy.Companion.REPLACE)
    suspend fun insert (prefs: UserPrefs)

    @Transaction
    suspend fun setPreferredRoutineId(routineId: Int){
        val current = getPrefs()?: UserPrefs()
        upsert(current.copy(preferredRoutineId = routineId))
    }

    @Insert(onConflict = OnConflictStrategy.Companion.REPLACE)
    suspend fun upsert(prefs: UserPrefs)
}