package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "pasto")
data class Pasto
    (@PrimaryKey(autoGenerate = true) val id: Int = 0,
     val descrizione: String,
     val calorie: Int,
     val carboidrati: Double,
     val proteine: Double,
     val grassi: Double,
     val data: String, // utile per collegarlo al giorno, ad esempio "05/09/2025"
     val tipo: String, // <- colazione, pranzo, cena, sputino
     val preferito: Boolean = false, // Così gestisco il cuoricino
     val frequenza: Int = 0 // quante volte l'hai usato
)
