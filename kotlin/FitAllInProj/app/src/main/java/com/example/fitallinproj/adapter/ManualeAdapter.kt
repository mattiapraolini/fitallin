package com.example.fitallinproj.adapter

import android.R
import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.core.net.toUri
import androidx.recyclerview.widget.RecyclerView
import com.bumptech.glide.Glide
import com.bumptech.glide.load.engine.DiskCacheStrategy
import com.example.fitallinproj.databinding.HeaderGroupBinding
import com.example.fitallinproj.databinding.ItemManualeExerciseBinding
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.model.ManualeItem

class ManualeAdapter(
    private var items: List<ManualeItem>,
    private val onExerciseClick: (ManualeItem.ExerciseItem) -> Unit
) : RecyclerView.Adapter<RecyclerView.ViewHolder>() {

    companion object {
        private const val TYPE_HEADER = 0
        private const val TYPE_EXERCISE = 1
    }

    fun submitList(newItems: List<ManualeItem>) {
        items = newItems
        notifyDataSetChanged()
    }

    override fun getItemViewType(position: Int): Int =
        when (items[position]) {
            is ManualeItem.GroupHeader -> TYPE_HEADER
            is ManualeItem.ExerciseItem -> TYPE_EXERCISE
        }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): RecyclerView.ViewHolder {
        return when (viewType) {
            TYPE_HEADER -> {
                val binding = HeaderGroupBinding.inflate(
                    LayoutInflater.from(parent.context), parent, false
                )
                HeaderViewHolder(binding)
            }
            TYPE_EXERCISE -> {
                val binding = ItemManualeExerciseBinding.inflate(
                    LayoutInflater.from(parent.context), parent, false
                )
                ExerciseViewHolder(binding)
            }
            else -> error("Invalid viewType")
        }
    }

    override fun getItemCount(): Int = items.size

    override fun onBindViewHolder(holder: RecyclerView.ViewHolder, position: Int) {
        when (holder) {
            is HeaderViewHolder -> holder.bind((items[position] as ManualeItem.GroupHeader).groupName)
            is ExerciseViewHolder -> {
                val item = items[position] as ManualeItem.ExerciseItem
                holder.bind(item.exercise, item, onExerciseClick)
            }
        }
    }

    inner class HeaderViewHolder(private val binding: HeaderGroupBinding) :
        RecyclerView.ViewHolder(binding.root) {
        fun bind(title: String) {
            binding.textGroupName.text = title.uppercase()
        }
    }

    inner class ExerciseViewHolder(private val binding: ItemManualeExerciseBinding) :
        RecyclerView.ViewHolder(binding.root) {

        fun bind(
            exercise: Exercise,
            item: ManualeItem.ExerciseItem,
            onExerciseClick: (ManualeItem.ExerciseItem) -> Unit
        ) {
            binding.imageExercise.imageTintList = null
            binding.imageExercise.setColorFilter(null)

            val placeholderRes = R.drawable.ic_menu_myplaces  //  drawable

            // Sorgente unica (Uri o drawable int) → evita qualsiasi overload ambiguity
            val source: Any = exercise.imageUri
                ?.takeIf { it.isNotBlank() }
                ?.toUri()
                ?: placeholderRes

            Glide.with(binding.imageExercise)
                .load(source)
                .placeholder(placeholderRes)
                .error(placeholderRes)
                .diskCacheStrategy(DiskCacheStrategy.AUTOMATIC)
                .centerCrop()
                .into(binding.imageExercise)

            binding.textExerciseName.text = exercise.name
            binding.root.setOnClickListener { onExerciseClick(item) }
        }

    }
}