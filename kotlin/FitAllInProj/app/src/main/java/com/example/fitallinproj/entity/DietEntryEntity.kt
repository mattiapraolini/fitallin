package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey


@Entity(tableName = "diet_entries")
data class DietEntryEntity(
    @PrimaryKey(autoGenerate = true) val id: Int = 0,
    val dayName: String,
    val mealType: String, // es: "AM" / "PM" per spuntini
    val foodName: String,
    val foodQuantity: String? = null, // quantità cibo
    val unit: String? = null, // unità di misura (es. g, ml, pz, qt)
    val mealTime: String? = null, // ora di spuntino
    val snackTime: String? = null, // ora salviamo l’orario
    val snackName: String? = null  // titolo completo dello spuntino

)
