package com.example.fitallinproj.fragments.nutrition

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.DialogFragment
import androidx.fragment.app.setFragmentResult
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.R
import com.example.fitallinproj.adapter.SezioneAdapter
import com.example.fitallinproj.helpers.MacroCalculation
import com.example.fitallinproj.model.Sezione
import com.google.gson.Gson

class NutHandbookFragment : DialogFragment() {

    private lateinit var recyclerView: RecyclerView
    private lateinit var sezioni: List<Sezione>

    private var selectionMode: Boolean = false
    private var mealType: String = "Colazione" // default

    companion object {
        fun newInstance(selectionMode: Boolean = false, mealType: String = "Colazione"): NutHandbookFragment {
            val fragment = NutHandbookFragment()
            val args = Bundle()
            args.putBoolean("selectionMode", selectionMode)
            args.putString("mealType", mealType)
            fragment.arguments = args
            return fragment
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        selectionMode = arguments?.getBoolean("selectionMode", false) ?: false
        mealType = arguments?.getString("mealType", "Colazione") ?: "Colazione"
    }

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        val view = inflater.inflate(R.layout.fragment_nut_handbook, container, false)

        recyclerView = view.findViewById(R.id.rvSezioni)
        recyclerView.layoutManager = LinearLayoutManager(requireContext())

        // Carica i dati dal JSON negli assets
        sezioni = loadSezioniFromAssets()

        // Collega l'adapter
        recyclerView.adapter = SezioneAdapter(sezioni) { selectedFood ->
            if (selectionMode) {

                showQuantityDialog(selectedFood) { quantity, unit ->

                    val qty = quantity.toDoubleOrNull() ?: 0.0
                    val nutrition = MacroCalculation.calculateNutrition(
                        foodName = selectedFood,
                        quantity = qty,
                        unit = unit,
                        lookup = sezioni.flatMap { sezione -> sezione.alimenti }.associateBy { it.nome }
                    )


                    // Determina la chiave corretta
                    val resultKey = if (mealType.startsWith("Spuntino")) {
                        "selectedFoodSnack"
                    } else {
                        "selectedFoodMain"
                    }

                    // Invia il risultato con la chiave appropriata
                    val bundle = Bundle().apply {
                        putString("foodName", selectedFood)
                        putString("mealType", mealType)
                        putString("foodQuantity", quantity)
                        putDouble("kcal", nutrition["kcal"] ?: 0.0)
                        putDouble("proteine", nutrition["proteine"] ?: 0.0)
                        putDouble("grassi", nutrition["grassi"] ?: 0.0)
                        putDouble("carboidrati", nutrition["carboidrati"] ?: 0.0)
                        putString("unit", unit)
                    }

                    setFragmentResult(resultKey, bundle)
                    dismiss() // chiudi il dialog
                }
            }
        }


        return view
    }

    private fun loadSezioniFromAssets(): List<Sezione> {
        val jsonString = requireContext().assets.open("aliments.json")
            .bufferedReader()
            .use { it.readText() }

        return Gson().fromJson(jsonString, Array<Sezione>::class.java).toList()
    }

    private fun showQuantityDialog(
        foodName: String,
        onConfirm: (String, String) -> Unit
    ) {
        val context = requireContext()

        // Input quantità
        val editText = android.widget.EditText(context).apply {
            hint = "Quantità"
            inputType = android.text.InputType.TYPE_CLASS_NUMBER or
                    android.text.InputType.TYPE_NUMBER_FLAG_DECIMAL
            setPadding(40, 40, 40, 40)
        }

        // RadioGroup per l’unità
        val radioGroup = android.widget.RadioGroup(context).apply {
            orientation = android.widget.LinearLayout.HORIZONTAL
            setPadding(40, 0, 40, 20)

            val units = listOf("g", "ml", "pz")

            units.forEach { unit ->
                val radio = android.widget.RadioButton(context).apply {
                    text = unit
                    id = View.generateViewId()
                }
                addView(radio)
            }

            check(getChildAt(0).id) // default = g
        }

        // Layout verticale creato via codice
        val layout = android.widget.LinearLayout(context).apply {
            orientation = android.widget.LinearLayout.VERTICAL
            addView(editText)
            addView(radioGroup)
            setPadding(20, 20, 20, 20)
        }

        androidx.appcompat.app.AlertDialog.Builder(context)
            .setTitle("Quantità per $foodName")
            .setView(layout)
            .setPositiveButton("Aggiungi") { _, _ ->
                val qty = editText.text.toString().trim()
                if (qty.isNotEmpty()) {
                    val selectedId = radioGroup.checkedRadioButtonId
                    val unit = layout.findViewById<android.widget.RadioButton>(selectedId).text.toString()
                    onConfirm(qty, unit)
                }
            }
            .setNegativeButton("Annulla", null)
            .show()
    }

}

