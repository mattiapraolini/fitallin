package com.example.fitallinproj.adapter

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageButton
import android.widget.ImageView
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView
import com.bumptech.glide.Glide
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.R
import com.example.fitallinproj.entity.RoutineExerciseCrossRef
import kotlin.let

class EserciziGruppoMuscolareAdapter(
    private val exercises: List<RoutineExerciseCrossRef>,
    private val exerciseMap: Map<Int, Exercise>,
    private val onRemoveExercise: (RoutineExerciseCrossRef) -> Unit
) : RecyclerView.Adapter<EserciziGruppoMuscolareAdapter.ExerciseViewHolder>() {

    inner class ExerciseViewHolder(view: View) : RecyclerView.ViewHolder(view) {
        val textName: TextView = view.findViewById(R.id.txtExerciseName)
        val textSetsReps: TextView = view.findViewById(R.id.txtSetsReps)
        val buttonRemove: ImageButton = view.findViewById(R.id.buttonDelete)
        val imageExercise: ImageView = view.findViewById(R.id.imgExercise)
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): ExerciseViewHolder {
        val v = LayoutInflater.from(parent.context).inflate(R.layout.item_exercise_selection, parent, false)
        return ExerciseViewHolder(v)
    }

    override fun onBindViewHolder(holder: ExerciseViewHolder, position: Int) {
        val exerciseCrossRef = exercises[position]
        val exercise = exerciseMap[exerciseCrossRef.exerciseId]
        holder.textName.text = exercise?.name ?: "Esercizio sconosciuto"
        holder.textSetsReps.text = "${exerciseCrossRef.sets} x ${exerciseCrossRef.reps}"
        holder.buttonRemove.setOnClickListener { onRemoveExercise(exerciseCrossRef) }
        exercise?.imageUri?.let { Glide.with(holder.imageExercise).load(it).into(holder.imageExercise) }
    }

    override fun getItemCount() = exercises.size
}