package com.example.fitallinproj.fragments.personal

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.navigation.findNavController
import androidx.recyclerview.widget.LinearLayoutManager
import com.example.fitallinproj.MainActivity
import com.example.fitallinproj.R
import com.example.fitallinproj.adapter.RecordAdapter
import com.example.fitallinproj.databinding.FragmentMeasurementsBinding
import com.example.fitallinproj.entity.Record
import com.example.fitallinproj.entity.RecordType
import com.example.fitallinproj.viewmodel.RecordViewModel
import com.google.android.material.tabs.TabLayout

class MeasurementsFragment : Fragment(R.layout.fragment_measurements) {

    private var _binding: FragmentMeasurementsBinding? = null
    private val binding get() = _binding!!

    private lateinit var recordViewModel: RecordViewModel
    private lateinit var recordAdapter: RecordAdapter

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FragmentMeasurementsBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        recordViewModel = (activity as MainActivity).recordViewModel

        setupRecyclerView()
        setupTabLayout()

        // (post setup)-> forza la selezione corretta della tab
        restoreTabSelection()

        setupFab()
    }


    private fun setupRecyclerView() {
        recordAdapter = RecordAdapter()
        binding.recordsRecyclerView.apply {
            layoutManager = LinearLayoutManager(requireContext())
            setHasFixedSize(true)
            adapter = recordAdapter
        }

        recordViewModel.allRecords.observe(viewLifecycleOwner) { recordList ->
            updateRecyclerView(recordList)
        }
    }

    private fun setupTabLayout() {
        binding.measurementsTab.addTab(binding.measurementsTab.newTab().setText("Biometriche"))
        binding.measurementsTab.addTab(binding.measurementsTab.newTab().setText("Prestazionali"))

        binding.measurementsTab.addOnTabSelectedListener(object : TabLayout.OnTabSelectedListener {
            // Listener per la tab selezionata
            override fun onTabSelected(tab: TabLayout.Tab) {
                val type = if (tab.position == 0) "biometric" else "performance"

                recordViewModel.currentRecordType = type   // Salva stato persistente

                updateRecyclerView(recordViewModel.allRecords.value ?: emptyList())
            }
            override fun onTabUnselected(tab: TabLayout.Tab) {}
            override fun onTabReselected(tab: TabLayout.Tab) {}
        })
    }

    private fun restoreTabSelection() {
        val index = if (recordViewModel.currentRecordType == "biometric") 0 else 1
        binding.measurementsTab.getTabAt(index)?.select()
    }


    private fun setupFab() {
        binding.addNoteFab.setOnClickListener {
            val bundle = Bundle()
            bundle.putString("recordType", recordViewModel.currentRecordType)
            it.findNavController().navigate(R.id.action_measurementsFragment_to_addRecordFragment, bundle)
        }
    }

    private fun updateRecyclerView(records: List<Record>) {
        val filteredList = records.filter { record ->
            when (recordViewModel.currentRecordType) {
                "biometric" -> record.type == RecordType.BIOMETRIC
                "performance" -> record.type == RecordType.PERFORMANCE
                else -> false
            }
        }
        recordAdapter.differ.submitList(filteredList)
        updateUI(filteredList)
    }

    private fun updateUI(records: List<Record>) {
        if (records.isNotEmpty()) {
            binding.tvNoRecords.visibility = View.GONE
            binding.recordsRecyclerView.visibility = View.VISIBLE
        } else {
            binding.tvNoRecords.visibility = View.VISIBLE
            binding.recordsRecyclerView.visibility = View.GONE
        }
    }


    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}
