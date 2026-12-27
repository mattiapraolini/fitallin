package com.example.fitallinproj.adapter

import android.os.Build
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.AbsListView
import android.widget.BaseAdapter
import android.widget.ImageView
import android.widget.TextView
import androidx.annotation.RequiresApi
import androidx.core.view.isVisible
import com.example.fitallinproj.model.DayUI
import com.example.fitallinproj.R
import java.time.LocalDate

class CalendarAdapter(
    private var items: List<DayUI> = emptyList()
) : BaseAdapter() {

    // dimensione fissa cella
    private var cellSizePx: Int = 0
    fun setCellSize(px: Int) {
        if (px != cellSizePx) {
            cellSizePx = px
            notifyDataSetChanged()
        }
    }

    fun submit(newItems: List<DayUI>) {
        items = newItems
        notifyDataSetChanged()
    }

    override fun getCount(): Int = items.size
    override fun getItem(position: Int): Any = items[position]
    override fun getItemId(position: Int): Long = position.toLong()

    @RequiresApi(Build.VERSION_CODES.O)
    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val view = convertView ?: LayoutInflater.from(parent.context)
            .inflate(R.layout.day_cell, parent, false)

        // sizing cella quadrata
        val lp = if (cellSizePx > 0) {
            // usa la dimensione imposta da fuori
            AbsListView.LayoutParams(cellSizePx, cellSizePx)
        } else {
            // fallback: stima dalla larghezza del GridView
            val w = parent.width
            val size = if (w > 0) w / 7 else ViewGroup.LayoutParams.WRAP_CONTENT
            AbsListView.LayoutParams(size, size)
        }
        if (view.layoutParams == null || view.layoutParams.height != lp.height || view.layoutParams.width != lp.width) {
            view.layoutParams = lp
        }

        val cell = items[position]
        val dayText = view.findViewById<TextView>(R.id.dayText)
        val dayIcon = view.findViewById<ImageView>(R.id.dayIcon)

        if (cell.date == null) {
            dayText.text = ""
            dayIcon.isVisible = false
            dayText.background = null
            view.alpha = .35f
            return view
        }

        dayText.text = cell.date.dayOfMonth.toString()

        val isToday = cell.date == LocalDate.now()
        if (isToday) {
            dayText.setBackgroundResource(R.drawable.bg_today)
        } else {
            dayText.background = null
        }

        when {
            cell.done -> {
                dayIcon.setImageResource(R.drawable.baseline_check_circle_24)
                dayIcon.isVisible = true
                view.alpha = 1f
            }
            cell.scheduled && !cell.past -> {
                dayIcon.setImageResource(R.drawable.baseline_fitness_center_24)
                dayIcon.isVisible = true
                view.alpha =  1f
            }
            else -> {
                dayIcon.isVisible = false
                view.alpha = if (cell.past) 0.6f else 1f
            }
        }
        return view
    }
}