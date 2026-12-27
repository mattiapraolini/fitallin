package com.example.fitallinproj.adapter

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.R
import com.example.fitallinproj.model.Alimento

class AlimentoAdapter(
    private val alimenti: List<Alimento>,
    private val onFoodClick: (foodName: String) -> Unit
) : RecyclerView.Adapter<AlimentoAdapter.AlimentoViewHolder>() {

    inner class AlimentoViewHolder(itemView: View) : RecyclerView.ViewHolder(itemView) {
        val tvNome: TextView = itemView.findViewById(R.id.tvNomeAlimento)
        val tvValori: TextView = itemView.findViewById(R.id.tvValoriAlimento)
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): AlimentoViewHolder {
        val view = LayoutInflater.from(parent.context)
            .inflate(R.layout.item_alimento, parent, false)
        return AlimentoViewHolder(view)
    }

    override fun onBindViewHolder(holder: AlimentoViewHolder, position: Int) {
        val alimento = alimenti[position]
        holder.tvNome.text = alimento.nome
        holder.tvValori.text =
            "Kcal: ${alimento.kcal} | Proteine: ${alimento.proteine}g | Grassi: ${alimento.grassi}g | Carboidrati: ${alimento.carboidrati}g"

        holder.itemView.setOnClickListener {
            onFoodClick(alimento.nome)
        }
    }

    override fun getItemCount(): Int = alimenti.size
}
