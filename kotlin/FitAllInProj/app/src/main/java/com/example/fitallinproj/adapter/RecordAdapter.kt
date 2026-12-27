package com.example.fitallinproj.adapter

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.navigation.findNavController
import androidx.recyclerview.widget.AsyncListDiffer
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.databinding.RecordLayoutBinding
import com.example.fitallinproj.entity.Record
import com.example.fitallinproj.entity.RecordType
import com.example.fitallinproj.fragments.personal.MeasurementsFragmentDirections
import java.text.SimpleDateFormat
import java.util.*

class RecordAdapter : RecyclerView.Adapter<RecordAdapter.RecordViewHolder>() {

    class RecordViewHolder(val binding: RecordLayoutBinding) : RecyclerView.ViewHolder(binding.root)

    private val differCallback = object : DiffUtil.ItemCallback<Record>() {
        override fun areItemsTheSame(oldItem: Record, newItem: Record): Boolean = oldItem.id == newItem.id
        override fun areContentsTheSame(oldItem: Record, newItem: Record): Boolean = oldItem == newItem
    }

    val differ = AsyncListDiffer(this, differCallback)

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): RecordViewHolder {
        val binding = RecordLayoutBinding.inflate(LayoutInflater.from(parent.context), parent, false)
        return RecordViewHolder(binding)
    }

    override fun getItemCount(): Int = differ.currentList.size

    override fun onBindViewHolder(holder: RecordViewHolder, position: Int) {
        val record = differ.currentList[position]

        val dateFormat = SimpleDateFormat("dd/MM/yyyy", Locale.getDefault())

        // Titolo generato in base alla data
        holder.binding.recordTitle.text = "Misurazione del ${dateFormat.format(Date(record.date))}"

        // Secondo campo dinamico gestito tramite biomType
        if (record.type == RecordType.BIOMETRIC) {
            // Mostra il TextView
            holder.binding.biomType.visibility = View.VISIBLE

            // Controlla se almeno uno dei campi opzionali è valorizzato
            val isAccurate = record.waist != null && record.neck != null && record.hips != null
            holder.binding.biomType.text = if (isAccurate) "Accurata" else "Semplice"

        } else {
            // Nascondi il TextView se PRESTAZIONALI
            holder.binding.biomType.visibility = View.GONE
        }

        // Descrizione basata sul tipo
        holder.binding.recordDesc.text = when(record.type) {
            RecordType.BIOMETRIC -> "Peso: ${record.weight} kg | Altezza: ${record.height} cm"
            RecordType.PERFORMANCE -> "${record.exercise}: ${record.max} kg"
        }

        // Click per modificare il record
        holder.itemView.setOnClickListener {
            val direction = MeasurementsFragmentDirections
                .actionMeasurementsFragmentToEditRecordFragment(record)
            it.findNavController().navigate(direction)
        }
    }
}


