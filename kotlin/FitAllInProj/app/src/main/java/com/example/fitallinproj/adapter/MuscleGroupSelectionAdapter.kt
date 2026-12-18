package com.example.fitallinproj.adapter

import android.R
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView

class MuscleGroupSelectionAdapter(
    private val items: List<String>,
    private val onSelect: (String) -> Unit
) : RecyclerView.Adapter<MuscleGroupSelectionAdapter.VH>() {

    private var selected: Int = -1

    inner class VH(v: View) : RecyclerView.ViewHolder(v) {
        val tv: TextView = v.findViewById(R.id.text1)
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): VH {
        val view = LayoutInflater.from(parent.context)
            .inflate(R.layout.simple_list_item_activated_1, parent, false)
        return VH(view)
    }

    override fun getItemCount() = items.size

    override fun onBindViewHolder(holder: VH, position: Int) {
        holder.tv.text = items[position]
        holder.itemView.isActivated = (selected == position)
        holder.itemView.setOnClickListener {
            val realPos = holder.adapterPosition
            if (realPos != RecyclerView.NO_POSITION) {
                selected = realPos
                notifyDataSetChanged()
                onSelect(items[realPos])
            }
        }
    }
}