package com.example.fitallinproj.adapter

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.R
import com.example.fitallinproj.model.CompletedRow
import android.graphics.Typeface
import android.text.SpannableStringBuilder
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.widget.ImageView

class CompletedAdapter :
    ListAdapter<CompletedRow, CompletedAdapter.ViewHolder>(DiffCallback) {

    companion object {
        private val DiffCallback = object : DiffUtil.ItemCallback<CompletedRow>() {
            // Chiave: exerciseId + tempi + set (sufficiente per differenziare righe del riepilogo)
            override fun areItemsTheSame(old: CompletedRow, new: CompletedRow): Boolean =
                old.exerciseId == new.exerciseId &&
                        old.workMs == new.workMs &&
                        old.recoveryMs == new.recoveryMs &&
                        old.sets == new.sets &&
                        old.steps == new.steps &&
                        old.distanceKm == new.distanceKm &&
                        old.sessions.size == new.sessions.size



            override fun areContentsTheSame(old: CompletedRow, new: CompletedRow): Boolean = old == new
        }
    }

    private val expandedExercises = mutableSetOf<Int>()

    init {
        // per animazioni più stabili quando cambia la lista
        setHasStableIds(true)
    }

    override fun getItemId(position: Int): Long {
        // ID stabile basato sui campi (evita flicker quando cambia il dataset)
        val row = getItem(position)
        val prime = 31L
        var h = 17L
        h = h * prime + row.exerciseId
        h = h * prime + row.workMs
        h = h * prime + row.recoveryMs
        h = h * prime + row.sets
        h = h * prime + row.steps
        h = h * prime + row.distanceKm.toBits()
        h = h * prime + row.sessions.size

        return h
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): ViewHolder {
        val v = LayoutInflater.from(parent.context)
            .inflate(R.layout.item_completed_session, parent, false)
        return ViewHolder(v, expandedExercises)
    }

    override fun onBindViewHolder(holder: ViewHolder, position: Int) {
        holder.bind(getItem(position))
    }

    class ViewHolder(view: View, private val expandedExercises: MutableSet<Int>) : RecyclerView.ViewHolder(view) {
        private val textExerciseName: TextView = view.findViewById(R.id.textExerciseName)
        private val textMeta: TextView = view.findViewById(R.id.textMeta)
        private val sessionsHeader: View = view.findViewById(R.id.sessionsHeader)
        private val textSessions: TextView = view.findViewById(R.id.textSessions)
        private val textSessionsHeader: TextView = view.findViewById(R.id.textSessionsHeader)
        private val iconArrow: ImageView = view.findViewById(R.id.iconArrow)

        private fun SpannableStringBuilder.addRow(
            label: String,
            value: String,
            valueColor: Int? = null
        ) {
            val startLabel = length
            append(label)
            setSpan(StyleSpan(Typeface.BOLD), startLabel, length, 0)

            val startVal = length
            append(value)
            valueColor?.let { setSpan(ForegroundColorSpan(it), startVal, length, 0) }
            append("\n")
        }

        fun bind(row: CompletedRow) {
            textExerciseName.text = row.exerciseName

            val primary = textMeta.currentTextColor
            val sb = SpannableStringBuilder()

            // Serie vs Sessioni
            if (!row.isExtra) {
                sb.addRow("Serie: ", row.sets.toString(), primary)
            } else {
                sb.addRow("Sessioni: ", row.sessions.size.toString(), primary)
            }
            sb.addRow("Tempo d'esecuzione: ", fmt(row.workMs), primary)
            sb.addRow("Tempo di recupero: ",  fmt(row.recoveryMs), primary)
            sb.addRow("Tempo totale: ",      fmt(row.workMs + row.recoveryMs), primary)

            if (row.steps > 0 || row.distanceKm > 0f) {
                val km = String.format("%.2f", row.distanceKm)
                sb.append("\n")
                sb.addRow("Passi: ", row.steps.toString(), primary)
                sb.addRow("Distanza percorsa: ", "$km km", primary)
            }

            // popolamento TextView principale
            textMeta.setText(sb, TextView.BufferType.SPANNABLE)

            // DETTAGLIO SESSIONI
            if (row.sessions.isEmpty()) {
                sessionsHeader.visibility = View.GONE
                textSessions.visibility = View.GONE
                return
            }

            if (row.sessions.size == 1) {
                sessionsHeader.visibility = View.GONE
                textSessions.visibility = View.VISIBLE

                val s = row.sessions.first()
                val km = String.format("%.2f", s.distanceKm)
                val label = s.timeLabel?.let { "Registrata alle $it" } ?: ""

                val single = SpannableStringBuilder().apply {
                    addRow(
                        "",
                        "Durata: ${fmt(s.workMs)} • Recupero: ${fmt(s.recoveryMs)}" +
                                (if (s.steps > 0 || s.distanceKm > 0f)
                                    " • Passi: ${s.steps} • Distanza: $km km"
                                else "") +
                                (if (label.isNotEmpty()) " • $label" else ""),
                        primary
                    )
                }
                textSessions.setText(single, TextView.BufferType.SPANNABLE)
                return
            }

            // più sessioni -> “Vedi/Nascondi sessioni”
            sessionsHeader.visibility = View.VISIBLE
            val expanded = expandedExercises.contains(row.exerciseId)
            textSessions.visibility = if (expanded) View.VISIBLE else View.GONE
            textSessionsHeader.text = if (expanded) "Nascondi sessioni" else "Vedi sessioni"
            iconArrow.setImageResource(
                if (expanded) R.drawable.baseline_keyboard_arrow_up_24
                else R.drawable.baseline_keyboard_arrow_down_24
            )

            if (expanded) {
                val sbDetails = SpannableStringBuilder()
                row.sessions.forEach { s ->
                    val km = String.format("%.2f", s.distanceKm)
                    val label = s.timeLabel?.let { "Registrata alle $it" } ?: ""
                    val idx = s.index
                    sbDetails.addRow(
                        "$idx° Sessione • ",
                        "Durata: ${fmt(s.workMs)} • Recupero: ${fmt(s.recoveryMs)}" +
                                (if (s.steps > 0 || s.distanceKm > 0f)
                                    " • Passi: ${s.steps} • Distanza: $km km"
                                else "") +
                                (if (label.isNotEmpty()) " • $label" else ""),
                        primary
                    )
                }
                textSessions.setText(sbDetails, TextView.BufferType.SPANNABLE)
            }

            sessionsHeader.setOnClickListener {
                if (expanded) expandedExercises.remove(row.exerciseId)
                else expandedExercises.add(row.exerciseId)
                (itemView.parent as? RecyclerView)?.adapter?.notifyItemChanged(adapterPosition)
            }
        }

        private fun fmt(msIn: Long): String {
            val ms = if (msIn < 0) 0 else msIn
            val s  = ms / 1000
            val m  = s / 60
            val sec = s % 60
            return "%02d:%02d".format(m, sec)
        }
    }
}




