package com.example.fitallinproj.adapter

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.R
import com.example.fitallinproj.entity.Pasto
import com.example.fitallinproj.model.SezionePasti

class SezionePastiAdapter(
    private var sezioni: List<SezionePasti>,
    private val onItemClick: (Pasto) -> Unit,
    private val onHeartClick: (Pasto, Boolean) -> Unit,
    private val isRiepilogo: Boolean = true
) : RecyclerView.Adapter<SezionePastiAdapter.SezioneViewHolder>() {

    private val childAdapters = mutableListOf<PastoAdapter>()

    inner class SezioneViewHolder(itemView: View) : RecyclerView.ViewHolder(itemView) {
        val titolo: TextView = itemView.findViewById(R.id.textTitoloSezione)
        val recyclerInterno: RecyclerView = itemView.findViewById(R.id.recyclerPastiInterno)
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): SezioneViewHolder {
        val view = LayoutInflater.from(parent.context)
            .inflate(R.layout.item_tipo, parent, false)
        return SezioneViewHolder(view)
    }

    override fun onBindViewHolder(holder: SezioneViewHolder, position: Int) {
        val sezione = sezioni[position]
        holder.titolo.text = sezione.titolo
        holder.recyclerInterno.layoutManager = LinearLayoutManager(holder.itemView.context)

        val adapter = PastoAdapter(
            sezione.pasti,
            onItemClick,
            onHeartClick,
            isRiepilogo
        )
        childAdapters.add(adapter)
        holder.recyclerInterno.adapter = adapter
    }

    fun getIdsSelezionati(): List<Int> = childAdapters.flatMap { it.getSelezionati() }

    override fun getItemCount(): Int = sezioni.size

    fun submitList(nuoveSezioni: List<SezionePasti>) {
        sezioni = nuoveSezioni
        notifyDataSetChanged()
    }
}