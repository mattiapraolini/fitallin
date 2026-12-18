package com.example.fitallinproj.adapter

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView
import com.bumptech.glide.Glide
import com.example.fitallinproj.R
import com.example.fitallinproj.entity.Exercise

class FreeActivityAdapter(
    private val onItemClick: (Exercise) -> Unit
) : RecyclerView.Adapter<FreeActivityAdapter.VH>() {

    private var items: List<Exercise> = emptyList()

    fun submit(list: List<Exercise>) {
        items = list
        notifyDataSetChanged()
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): VH {
        val v = LayoutInflater.from(parent.context)
            .inflate(R.layout.item_manuale_exercise, parent, false)
        return VH(v, onItemClick)
    }

    override fun onBindViewHolder(holder: VH, position: Int) = holder.bind(items[position])
    override fun getItemCount(): Int = items.size

    class VH(view: View, private val onClick: (Exercise) -> Unit) : RecyclerView.ViewHolder(view) {
        private val image: ImageView = view.findViewById(R.id.imageExercise)
        private val name: TextView = view.findViewById(R.id.textExerciseName)

        fun bind(item: Exercise) {
            name.text = item.name
            Glide.with(image.context)
                .load(item.imageUri)
                .into(image)
            itemView.setOnClickListener { onClick(item) }
        }
    }
}
