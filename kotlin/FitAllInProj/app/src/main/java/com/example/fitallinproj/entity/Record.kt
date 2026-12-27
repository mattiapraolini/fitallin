package com.example.fitallinproj.entity

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.io.Serializable

@Entity(tableName = "record")
data class Record(
    @PrimaryKey(autoGenerate = true)
    val id: Int = 0,

    val date: Long = System.currentTimeMillis(),

    // BIOMETRIC DATA
    val weight: Float? = null,
    val height: Float? = null,
    // optional circumference fields (cm)
    val waist: Float? = null,   // circonferenza vita (cm)
    val neck: Float? = null,    // circonferenza collo (cm)
    val hips: Float? = null,    // circonferenza fianchi (cm) - donne

    // PERFORMANCE DATA
    val max: Float? = null,
    val exercise: String? = null,

    val type: RecordType
) : Serializable

enum class RecordType {
    BIOMETRIC,
    PERFORMANCE
}
