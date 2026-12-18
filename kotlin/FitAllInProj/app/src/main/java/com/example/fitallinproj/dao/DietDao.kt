package com.example.fitallinproj.dao

import androidx.room.*
import com.example.fitallinproj.entity.DietEntryEntity

@Dao
interface DietDao {

    @Query("SELECT * FROM diet_entries WHERE dayName = :day AND mealType = :meal")
    suspend fun getFoodsForMeal(day: String, meal: String): List<DietEntryEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertFood(entry: DietEntryEntity)

    @Delete
    suspend fun deleteFood(entry: DietEntryEntity)

    @Query("DELETE FROM diet_entries WHERE dayName = :day AND mealType = :meal AND foodName = :food")
    suspend fun deleteFoodByName(day: String, meal: String, food: String)

    @Query("UPDATE diet_entries SET mealTime = :newTime WHERE dayName = :day AND mealType = :meal")
    fun updateMealTime(day: String, meal: String, newTime: String)

    @Query("DELETE FROM diet_entries WHERE dayName = :day AND snackName = :snackName AND foodName = :food")
    fun deleteSnackFood(day: String, snackName: String, food: String)

    // Per i test:
    @Query("SELECT * FROM diet_entries")
    suspend fun getAllFoodsTest(): List<DietEntryEntity>

}
