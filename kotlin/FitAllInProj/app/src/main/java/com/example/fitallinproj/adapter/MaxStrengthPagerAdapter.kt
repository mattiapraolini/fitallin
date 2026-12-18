package com.example.fitallinproj.adapter

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.R
import com.example.fitallinproj.entity.MaxStrengthItem

class MaxStrengthPagerAdapter(
    private val items: List<MaxStrengthItem>,
    private val onInfoClick: (String) -> Unit
) : RecyclerView.Adapter<MaxStrengthPagerAdapter.ViewHolder>() {

    inner class ViewHolder(view: View) : RecyclerView.ViewHolder(view) {
        val label: TextView = view.findViewById(R.id.tvMaxLabel)
        val value: TextView = view.findViewById(R.id.tvMaxValue)
        val info: ImageView = view.findViewById(R.id.ivMaxInfo)
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): ViewHolder {
        val view = LayoutInflater.from(parent.context)
            .inflate(R.layout.item_max_strength, parent, false)
        return ViewHolder(view)
    }

    override fun onBindViewHolder(holder: ViewHolder, position: Int) {
        val item = items[position]

        // Titolo dinamico
        holder.label.text = "1-RM ${item.exercise}"

        // Valore o placeholder
        if (item.max != null && item.max > 0f) {
            holder.value.text = "${item.max.toInt()} kg"
            holder.value.alpha = 1f
            holder.info.isEnabled = true
            holder.info.alpha = 1f
        } else {
            holder.value.text = "-- kg"
            holder.value.alpha = 0.5f
            holder.info.isEnabled = false
            holder.info.alpha = 0.4f
        }

        holder.info.setOnClickListener {
            onInfoClick(item.exercise)
        }
    }

    override fun getItemCount() = items.size
}
