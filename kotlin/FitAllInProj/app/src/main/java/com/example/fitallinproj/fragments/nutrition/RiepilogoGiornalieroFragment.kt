package com.example.fitallinproj.fragments.nutrition

import androidx.fragment.app.Fragment
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.recyclerview.widget.LinearLayoutManager
import com.example.fitallinproj.databinding.RiepilogoGiornalieroBinding
import com.example.fitallinproj.viewmodel.PastoViewModel
import com.example.fitallinproj.model.SezionePasti
import com.example.fitallinproj.adapter.SezionePastiAdapter
import androidx.fragment.app.activityViewModels
import com.example.fitallinproj.viewmodel.GiornoViewModel

class RiepilogoGiornalieroFragment : Fragment() {
    private var _binding: RiepilogoGiornalieroBinding? = null
    private val binding get() = _binding!!

    private val pastoViewModel: PastoViewModel by activityViewModels()
    private val giornoVM: GiornoViewModel by activityViewModels()

    private lateinit var sectionAdapter: SezionePastiAdapter

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = RiepilogoGiornalieroBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        // Osserva la data selezionata nel GiornoViewModel
        giornoVM.giornoSelezionato.observe(viewLifecycleOwner) { data ->
            pastoViewModel.getPastiByData(data.toString()).observe(viewLifecycleOwner) { listaPasti ->
                // Raggruppa i pasti per tipo (Colazione, Pranzo, Cena, Spuntino)
                val mappa = listaPasti.groupBy { it.tipo }


                val sezioni = mappa.map { (tipo, pasti) ->
                    SezionePasti(titolo = tipo, pasti = pasti)
                }


                if (!::sectionAdapter.isInitialized) {
                    sectionAdapter = SezionePastiAdapter(
                        sezioni = emptyList(),
                        onItemClick = { pasto -> },
                        onHeartClick = { pasto, _ -> }
                    )
                    binding.recyclerPasto.layoutManager = LinearLayoutManager(requireContext())
                    binding.recyclerPasto.adapter = sectionAdapter
                }

                // Passa la lista aggiornata
                sectionAdapter.submitList(sezioni)
            }
        }


        binding.imageButtonDelete.setOnClickListener {
            val idsDaEliminare = sectionAdapter.getIdsSelezionati()
            if (idsDaEliminare.isNotEmpty()) {
                pastoViewModel.cancellaPasti(idsDaEliminare)
            }
        }
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}