package com.example.fitallinproj.fragments.nutrition

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Toast
import androidx.fragment.app.Fragment
import androidx.fragment.app.activityViewModels
import androidx.navigation.fragment.findNavController
import com.example.fitallinproj.databinding.RegistrazionePastiBinding
import com.example.fitallinproj.entity.Pasto
import com.example.fitallinproj.viewmodel.ContatoreViewModel
import com.example.fitallinproj.viewmodel.GiornoViewModel
import com.example.fitallinproj.viewmodel.PastoViewModel
import java.time.LocalDate


class RegistrazionePasti : Fragment(){
    private var _binding: RegistrazionePastiBinding? = null
    private val binding get() = _binding!!


    private val pastoViewModel: PastoViewModel by activityViewModels()

    // Contatore
    private val contatoreVM: ContatoreViewModel by activityViewModels()

    // Data selezionata dal calendario
    private val giornoVM: GiornoViewModel by activityViewModels()

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        _binding = RegistrazionePastiBinding.inflate(inflater, container, false)
        return binding.root
    }


    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        // Leggo il tipo pasto (es. "colazione, pranzo, ....)
        val tipoPasto = arguments?.getString("tipoPasto") ?: "Generico"

        // Imposto il titolo nel textview
        binding.tipoPastotextView2.text = tipoPasto

        // Una volta che l'utente clicca su aggiungi le informazioni vengono salvate in queste variabili
        binding.btnAggiungi.setOnClickListener {
            val descrizione = binding.editDescrizione.text.toString()
            val calorie = binding.editCalorie.text.toString().toIntOrNull() ?:0
            val carbo = binding.editCarbo.text.toString().replace(',','.').toDoubleOrNull() ?:0.0
            val proteine = binding.editProteine.text.toString().replace(',','.').toDoubleOrNull() ?:0.0
            val grassi = binding.editGrassi.text.toString().replace(',','.').toDoubleOrNull() ?:0.0


            if(descrizione.isNotBlank()){
                val nuovoPasto = Pasto(
                    id = 0, // autogenerato
                    descrizione = descrizione,
                    calorie = calorie,
                    carboidrati = carbo,
                    proteine = proteine,
                    grassi = grassi,
                    data = giornoVM.giornoSelezionato.value?.toString() ?: LocalDate.now().toString(),
                    tipo = tipoPasto
                )

                pastoViewModel.inserisciPasto(nuovoPasto)


                Toast.makeText(requireContext(), "Pasto Aggiunto", Toast.LENGTH_SHORT).show()
                contatoreVM.incrementa()

                findNavController().popBackStack()
            }
            else {
                Toast.makeText(requireContext(), "La descrizione non può essere vuota", Toast.LENGTH_SHORT).show()
            }
        }
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }

}

