package com.example.fitallinproj.adapter


import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Filter
import android.widget.Filterable
import android.widget.ImageButton
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.R
import com.example.fitallinproj.entity.Pasto

class PastoAdapter(
    private var listaPasti: List<Pasto>,

    private val onItemClick: (Pasto) -> Unit,
    private val onHeartClick: (Pasto, Boolean) -> Unit,
    private val isRiepilogo: Boolean = false
) : RecyclerView.Adapter<PastoAdapter.PastoViewHolder>(), Filterable {


    private val selezionati = mutableSetOf<Int>()

    // Copia della lista completa per i filtri
    private var listaCompleta: List<Pasto> = listaPasti

    // stato del filtro
    private var filtroCategoria: Categoria = Categoria.FREQUENTI


    fun setCategoria(cat: Categoria){
        filtroCategoria = cat
    }

    fun getCategoria(): Categoria = filtroCategoria

    fun getSelezionati(): Set<Int> = selezionati



    enum class Categoria{FREQUENTI, PREFERITI, RECENTI, DIETA}


    inner class PastoViewHolder(itemView: View) : RecyclerView.ViewHolder(itemView) {
        val descrizione: TextView = itemView.findViewById(R.id.editDescrizione)
        val calorie: TextView = itemView.findViewById(R.id.editCalorie)
        val heart: ImageButton = itemView.findViewById(R.id.imgAction)


        fun bind(pasto: Pasto) {
            descrizione.text = pasto.descrizione
            calorie.text = "${pasto.calorie} kcal"

            if(isRiepilogo){
                val checked = selezionati.contains(pasto.id)
                heart.setImageResource(
                    if(checked) R.drawable.baseline_check_box_24
                    else
                        R.drawable.outline_check_box_outline_blank_24)

                heart.setOnClickListener {
                    if (checked) selezionati.remove(pasto.id)
                    else selezionati.add(pasto.id)
                    notifyItemChanged(adapterPosition)}

                itemView.setOnClickListener {onItemClick(pasto)}
            }
            else{

                heart.setImageResource(
                    if (pasto.preferito) R.drawable.outline_favorite_24
                    else R.drawable.baseline_favorite_border_24
                )
                heart.setOnClickListener {
                    val nuovoStato = !pasto.preferito
                    val mutable = listaPasti.toMutableList()
                    mutable[adapterPosition] = pasto.copy(preferito = nuovoStato)
                    listaPasti = mutable
                    notifyItemChanged(adapterPosition)
                    onHeartClick(pasto, nuovoStato)
                }
                itemView.setOnClickListener { onItemClick(pasto) }
            }

        }
    }


    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): PastoViewHolder {
        val view = LayoutInflater.from(parent.context)
            .inflate(R.layout.item_pasto, parent, false)
        return PastoViewHolder(view)
    }

    override fun onBindViewHolder(holder: PastoViewHolder, position: Int) {
        holder.bind(listaPasti[position])
    }

    override fun getItemCount(): Int = listaPasti.size


    fun aggiornaLista(nuoviPasti: List<Pasto>) {
        listaPasti = nuoviPasti
        listaCompleta = nuoviPasti
        notifyDataSetChanged()
    }




    override fun getFilter(): Filter? {
        return object: Filter(){
            override fun performFiltering(constraint: CharSequence?): FilterResults? {
                val query = constraint?.toString()?.lowercase() ?: ""
                var filtrata = if (query.isEmpty()) {
                    listaCompleta
                }
                else {
                    listaCompleta.filter { it.descrizione.lowercase().contains(query) }
                }


                filtrata = when(filtroCategoria) {
                    Categoria.FREQUENTI -> filtrata.filter { it.frequenza >= 3 }
                    Categoria.PREFERITI -> filtrata.filter {it.preferito}
                    Categoria.RECENTI -> filtrata
                    Categoria.DIETA -> filtrata

                }
                return FilterResults().apply { values = filtrata }
            }

            @Suppress("UNCHECKED_CAST")
            override fun publishResults(constraint: CharSequence?, results: FilterResults?) {
                listaPasti = results?.values as? List<Pasto> ?: emptyList()
                notifyDataSetChanged()
            }
        }
    }
}
