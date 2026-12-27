package com.example.fitallinproj.adapter

import android.graphics.Color
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import com.bumptech.glide.Glide
import com.example.fitallinproj.R
import com.example.fitallinproj.model.SummaryItem
import kotlin.text.isNullOrBlank


class SummaryAdapter(
) : ListAdapter<SummaryItem, RecyclerView.ViewHolder>(DIFF) {

    private companion object {
        const val VT_DAY = 1
        const val VT_GROUP = 2
        const val VT_EX = 3

        val DIFF = object : DiffUtil.ItemCallback<SummaryItem>() {
            override fun areItemsTheSame(oldItem: SummaryItem, newItem: SummaryItem): Boolean {
                return when {
                    oldItem is SummaryItem.DayHeader && newItem is SummaryItem.DayHeader ->
                        oldItem.label == newItem.label
                    oldItem is SummaryItem.GroupHeader && newItem is SummaryItem.GroupHeader ->
                        oldItem.group == newItem.group
                    oldItem is SummaryItem.ExerciseRow && newItem is SummaryItem.ExerciseRow ->
                        oldItem.name == newItem.name &&
                                oldItem.sets == newItem.sets &&
                                oldItem.reps == newItem.reps &&
                                oldItem.imageUri == newItem.imageUri
                    else -> false
                }
            }

            override fun areContentsTheSame(oldItem: SummaryItem, newItem: SummaryItem): Boolean {
                return oldItem == newItem
            }
        }
    }

    override fun getItemViewType(position: Int): Int = when (getItem(position)) {
        is SummaryItem.DayHeader   -> VT_DAY
        is SummaryItem.GroupHeader -> VT_GROUP
        is SummaryItem.ExerciseRow -> VT_EX
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): RecyclerView.ViewHolder {
        val inf = LayoutInflater.from(parent.context)
        return when (viewType) {
            VT_DAY -> DayVH(inf.inflate(R.layout.item_summary_day, parent, false))
            VT_GROUP -> GroupVH(inf.inflate(R.layout.item_summary_group, parent, false))
            else -> ExVH(inf.inflate(R.layout.item_exercise_selection, parent, false))
        }
    }

    override fun onBindViewHolder(holder: RecyclerView.ViewHolder, position: Int) {
        when (holder) {
            is DayVH -> holder.bind(getItem(position) as SummaryItem.DayHeader)
            is GroupVH -> holder.bind(getItem(position) as SummaryItem.GroupHeader)
            is ExVH -> holder.bind(getItem(position) as SummaryItem.ExerciseRow)
        }
    }

    // ViewHolder: Giorno
    private class DayVH(v: View) : RecyclerView.ViewHolder(v) {
        private val tv: TextView = v.findViewById(R.id.textDay)
        fun bind(row: SummaryItem.DayHeader) {
            tv.text = row.label
           // tv.setTextColor(Color.BLACK)
        }
    }

    // ViewHolder: Gruppo
    private class GroupVH(v: View) : RecyclerView.ViewHolder(v) {
        private val tv: TextView = v.findViewById(R.id.textGroup)
        fun bind(row: SummaryItem.GroupHeader) {
            tv.text = row.group
            tv.setTextColor(Color.BLACK)
        }
    }

    // ViewHolder: Esercizio (riusa item_exercise_selection)
    private class ExVH(v: View) : RecyclerView.ViewHolder(v) {
        private val img: ImageView = v.findViewById(R.id.imgExercise)
        private val name: TextView = v.findViewById(R.id.txtExerciseName)
        private val setsReps: TextView = v.findViewById(R.id.txtSetsReps)
        private val trash: View? = v.findViewById(R.id.buttonDelete) // se nel layout c'è
        private val root: View = v

        fun bind(row: SummaryItem.ExerciseRow) {
            // nome + "4 x 10"
            name.text = row.name
            name.setTextColor(Color.BLACK)

            setsReps.text = "${row.sets} x ${row.reps}"
            setsReps.setTextColor(Color.BLACK)

            // immagine (se presente)
            if (!row.imageUri.isNullOrBlank()) {
                Glide.with(img).load(row.imageUri).into(img)
            } else {
                img.setImageDrawable(null)
            }

            // in riepilogo niente azioni
            trash?.visibility = View.GONE
            root.isClickable = false
            root.isFocusable = false
        }
    }
}