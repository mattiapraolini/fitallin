package com.example.fitallinproj.dao

import androidx.lifecycle.LiveData
import androidx.room.Dao
import androidx.room.Delete
import androidx.room.Insert
import androidx.room.Query
import com.example.fitallinproj.entity.Pasto
import com.example.fitallinproj.model.PastoSuggerimento

    @Dao
    interface PastoDao {
        @Insert
        suspend fun inserisciPasto(pasto: Pasto)

        @Delete
        suspend fun cancellaPasto(pasto: Pasto)

        @Query("SELECT SUM(calorie) FROM pasto WHERE data = :data")
        suspend fun getKcalTotaliByData(data: String): Int?

        @Query("SELECT SUM(carboidrati) FROM pasto WHERE data = :data")
        suspend fun getCarboidratiTotaliByData(data: String): Double?

        @Query("SELECT SUM(proteine) FROM pasto WHERE data = :data")
        suspend fun getProteineTotaliByData(data: String): Double?

        @Query("SELECT SUM(grassi) FROM pasto WHERE data = :data")
        suspend fun getGrassiTotaliByData(data: String): Double?

        // Somma per tipo pasto (colazione, pranzo, cena)
        @Query("SELECT SUM(calorie) FROM pasto WHERE data = :data AND tipo = :tipo")
        suspend fun getKcalByDataAndTipo(data: String, tipo: String): Int?

        // Nuova query per RicercaPasti (suggerimenti recenti)
        @Query("""
        SELECT descrizione,
               calorie,
               MAX(data) AS ultimaData,
               MAX(CASE WHEN preferito = 1 THEN 1 ELSE 0 END) AS preferito,
               COUNT(*) AS frequenza
               
        FROM pasto
        GROUP BY descrizione
        ORDER BY MAX(data) DESC, MAX(id) DESC, COUNT(*) DESC
    """)
        fun getSuggerimentiRecenti(): LiveData<List<PastoSuggerimento>>


        @Query("UPDATE pasto SET preferito = :preferito WHERE descrizione = :descrizione")
        suspend fun aggiornaPreferito(descrizione: String, preferito: Boolean)


        // Nuova query per RicercaPasti (suggerimenti preferiti)
        @Query("""
    SELECT descrizione,
           MAX(calorie) AS calorie,
           MAX(data)    AS ultimaData,
           1 AS preferito,
           COUNT(*) AS frequenza
    FROM pasto
    GROUP BY descrizione
    HAVING MAX(CASE WHEN preferito = 1 THEN 1 ELSE 0 END) = 1
    ORDER BY MAX(data) DESC
""")
        fun getPreferitiUnici(): LiveData<List<PastoSuggerimento>>


        // // Nuova query per RicercaPasti (suggerimenti frequenti)
        @Query("""
    SELECT descrizione,
           MAX(calorie) AS calorie,
           MAX(data)    AS ultimaData,
           MAX(CASE WHEN preferito = 1 THEN 1 ELSE 0 END) AS preferito,
           COUNT(*) AS frequenza
    FROM pasto
    GROUP BY descrizione
    HAVING COUNT(*) >= 3
    ORDER BY descrizione COLLATE NOCASE ASC
""")
        fun getFrequentiUnici(): LiveData<List<PastoSuggerimento>>


        @Query("SELECT * FROM pasto WHERE descrizione = :descrizione LIMIT 1")
        suspend fun getPastoByDescrizione(descrizione: String): Pasto?

        @Query("SELECT * FROM pasto WHERE data =:data")
        fun getPastiByData(data: String): LiveData<List<Pasto>>


        // cancella più pasti alla volta
        @Query("DELETE FROM pasto WHERE id IN (:ids)")
        suspend fun cancellaPasti(ids: List<Int>)

    }