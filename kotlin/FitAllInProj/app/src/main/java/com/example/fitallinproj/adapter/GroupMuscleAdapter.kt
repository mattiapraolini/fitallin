package com.example.fitallinproj.adapter

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.ImageButton
import android.widget.TextView
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.R
import com.example.fitallinproj.entity.RoutineExerciseCrossRef

class GroupMuscleAdapter(
    private var gruppi: List<String>,
    private val getEserciziDelGruppo: (String) -> List<RoutineExerciseCrossRef>,
    private val exerciseMap: Map<Int, Exercise>,
    private val onAggiungiEsercizio: (String) -> Unit,
    private val onRemoveExercise: (String, RoutineExerciseCrossRef) -> Unit,
    private val onRemoveGroup: (String) -> Unit,
) : RecyclerView.Adapter<GroupMuscleAdapter.GroupViewHolder>() {

    override fun onCreateViewHolder(
        parent: ViewGroup, viewType: Int): GroupViewHolder {
        val v = LayoutInflater.from(parent.context).inflate(R.layout.item_muscle_group, parent, false)
        return GroupViewHolder(v)
    }

    inner class GroupViewHolder(view: View) : RecyclerView.ViewHolder(view) {
        val textGruppo: TextView = view.findViewById(R.id.txtGruppoMuscolare)
        val buttonAggiungi: Button = view.findViewById(R.id.buttonAggiungiEsercizio)
        val rvEsercizi: RecyclerView = view.findViewById(R.id.rvEsercizi)
        val buttonRimuoviGruppo: ImageButton = view.findViewById(R.id.buttonRimuoviGruppo)
    }

    override fun onBindViewHolder(holder: GroupViewHolder, position: Int) {
        val group = gruppi[position]
        holder.textGruppo.text = group
        holder.buttonAggiungi.setOnClickListener { onAggiungiEsercizio(group) }
        holder.buttonRimuoviGruppo.setOnClickListener { onRemoveGroup(group) }

        val esercizi = getEserciziDelGruppo(group)
        holder.rvEsercizi.layoutManager = LinearLayoutManager(holder.itemView.context)
        holder.rvEsercizi.adapter = EserciziGruppoMuscolareAdapter(
            esercizi,
            exerciseMap,
            onRemoveExercise = { ex -> onRemoveExercise(group, ex) }
        )
    }

    override fun getItemCount() = gruppi.size
    fun update(newGruppi: List<String>) { gruppi = newGruppi; notifyDataSetChanged() }
}