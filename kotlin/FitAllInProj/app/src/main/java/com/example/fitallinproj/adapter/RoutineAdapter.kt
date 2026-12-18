package com.example.fitallinproj.adapter

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.fragment.app.FragmentActivity
import androidx.recyclerview.widget.RecyclerView
import com.bumptech.glide.Glide
import com.example.fitallinproj.R
import com.example.fitallinproj.fragments.workout.ExerciseDetailsBottomSheet
import com.example.fitallinproj.model.RoutineItem

class RoutineAdapter(
    private var items: List<RoutineItem>,
    private val activity: FragmentActivity,
    private val fromCalendar: Boolean,
    private val dateEpoch: Long
) : RecyclerView.Adapter<RecyclerView.ViewHolder>() {

    companion object {
        private const val TYPE_DAY_HEADER = 0
        private const val TYPE_HEADER = 1
        private const val TYPE_EXERCISE = 2
    }

    override fun getItemViewType(position: Int): Int = when (items[position]) {
        is RoutineItem.DayHeader    -> TYPE_DAY_HEADER
        is RoutineItem.Header       -> TYPE_HEADER
        is RoutineItem.ExerciseItem -> TYPE_EXERCISE
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): RecyclerView.ViewHolder =
        when (viewType) {
            TYPE_DAY_HEADER -> DayHeaderViewHolder(
                LayoutInflater.from(parent.context)
                    .inflate(R.layout.item_day_header, parent, false)
            )
            TYPE_HEADER -> HeaderViewHolder(
                LayoutInflater.from(parent.context)
                    .inflate(R.layout.item_routine_header, parent, false)
            )
            TYPE_EXERCISE -> ExerciseViewHolder(
                LayoutInflater.from(parent.context)
                    .inflate(R.layout.item_routine_exercise, parent, false)
            )
            else -> throw IllegalArgumentException("Tipo sconosciuto")
        }

    override fun onBindViewHolder(holder: RecyclerView.ViewHolder, position: Int) {
        when (val item = items[position]) {
            is RoutineItem.DayHeader    -> (holder as DayHeaderViewHolder).bind(item)
            is RoutineItem.Header       -> (holder as HeaderViewHolder).bind(item)
            is RoutineItem.ExerciseItem -> (holder as ExerciseViewHolder).bind(item)
        }
    }

    override fun getItemCount() = items.size

    fun updateItems(newItems: List<RoutineItem>) {
        items = newItems
        notifyDataSetChanged()
    }

    // Header di gruppo
    inner class HeaderViewHolder(view: View) : RecyclerView.ViewHolder(view) {
        private val headerText: TextView = view.findViewById(R.id.textHeader)
        fun bind(item: RoutineItem.Header) { headerText.text = item.groupName }
    }

    // Header "Giorno N"
    inner class DayHeaderViewHolder(view: View) : RecyclerView.ViewHolder(view) {
        private val textView: TextView = itemView.findViewById(R.id.textGiorno)
        fun bind(item: RoutineItem.DayHeader) { textView.text = item.dayName }
    }

    // Riga esercizio
    inner class ExerciseViewHolder(view: View) : RecyclerView.ViewHolder(view) {
        private val exerciseImage: ImageView = view.findViewById(R.id.imageExercise)
        private val exerciseName: TextView = view.findViewById(R.id.textExerciseName)
        private val exerciseSetsReps: TextView = view.findViewById(R.id.textSetsReps)

        fun bind(item: RoutineItem.ExerciseItem) {
            exerciseName.text = item.exerciseName

            // Sets x Reps
            if (item.showSetsReps && item.sets > 0 ) {
                exerciseSetsReps.visibility = View.VISIBLE
                exerciseSetsReps.text = if(item.reps > 0) {
                    "${item.sets}x${item.reps}"
                } else {
                    "${item.sets}x"
                }
            } else {
                exerciseSetsReps.visibility = View.GONE
                exerciseSetsReps.text = ""
            }
            // Immagine
            Glide.with(exerciseImage.context)
                .load(item.imageUri)
                .into(exerciseImage)

            // Esercizio EXTRA (Attività libera)
            // - le free activity non mostrano serie/rep
            val isExtra =
                !item.showSetsReps ||
                        item.muscleGroup.equals("Extra", ignoreCase = true)

            // Click: apri bottom sheet
            itemView.setOnClickListener {
                if (fromCalendar) {
                    // Set totali: per EXTRA consideriamo una singola "sessione"
                    val totalSets = if (isExtra) 1 else item.sets.coerceAtLeast(1)

                    // Recupero: usa quello del modello se > 0, altrimenti fallback a 90
                    val restSeconds = item.restSeconds.takeIf { it > 0 } ?: 90

                    ExerciseDetailsBottomSheet.newFromCalendar(
                        name        = item.exerciseName,
                        gifUri      = item.gifUri ?: "",
                        description = item.description,
                        muscleGroup = item.muscleGroup,
                        dateEpoch   = dateEpoch,
                        totalSets   = totalSets,
                        totalReps   = item.reps,
                        recoverySeconds = restSeconds,
                        exerciseId  = item.exerciseId,
                        isExtra     = isExtra
                    ).show(activity.supportFragmentManager, "exercise_details")
                } else {
                    ExerciseDetailsBottomSheet.newIstance(
                        exerciseId    = item.exerciseId,
                        name          = item.exerciseName,
                        gifUri        = item.gifUri ?: "",
                        description   = item.description,
                        muscleGroup   = item.muscleGroup,
                        isUserCreated = item.editable,
                        restSeconds   = item.restSeconds,
                        showEditDelete = false
                        // comportamento classico
                    ).show(activity.supportFragmentManager, "exercise_details")
                }
            }
        }
    }
}