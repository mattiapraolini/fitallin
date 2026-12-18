package com.example.fitallinproj.adapter

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.R
import com.example.fitallinproj.model.Sezione

class SezioneAdapter(
    private val sezioni: List<Sezione>,
    private val onFoodSelected: (foodName: String) -> Unit
) : RecyclerView.Adapter<SezioneAdapter.SezioneViewHolder>() {

    inner class SezioneViewHolder(itemView: View) : RecyclerView.ViewHolder(itemView) {
        val tvTitolo: TextView = itemView.findViewById(R.id.tvTitoloSezione)
        val rvAlimenti: RecyclerView = itemView.findViewById(R.id.rvAlimenti)
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): SezioneViewHolder {
        val view = LayoutInflater.from(parent.context)
            .inflate(R.layout.item_sezione, parent, false)
        return SezioneViewHolder(view)
    }

    override fun onBindViewHolder(holder: SezioneViewHolder, position: Int) {
        val sezione = sezioni[position]
        holder.tvTitolo.text = sezione.nomeSezione

        holder.rvAlimenti.layoutManager = LinearLayoutManager(holder.itemView.context)
        holder.rvAlimenti.adapter = AlimentoAdapter(sezione.alimenti) { selectedFood ->
            onFoodSelected(selectedFood) // Passa al fragment
        }

        // Espandi / collassa la sezione
        holder.rvAlimenti.visibility = if (sezione.isExpanded) View.VISIBLE else View.GONE
        holder.tvTitolo.setOnClickListener {
            sezione.isExpanded = !sezione.isExpanded
            notifyItemChanged(position)
        }
    }

    override fun getItemCount(): Int = sezioni.size
}
