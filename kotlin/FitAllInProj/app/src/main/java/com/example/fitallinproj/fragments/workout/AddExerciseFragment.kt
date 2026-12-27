package com.example.fitallinproj.fragments.workout

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.text.method.ScrollingMovementMethod
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.AdapterView
import android.widget.ArrayAdapter
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.updatePadding
import androidx.fragment.app.Fragment
import androidx.fragment.app.setFragmentResult
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import com.bumptech.glide.Glide
import com.example.fitallinproj.R
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.databinding.FragmentAddExerciseBinding
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.util.MuscleGroups
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlin.math.max

class AddExerciseFragment : Fragment() {

    companion object {
        const val ARG_EXERCISE_ID = "exerciseId"
    }

    private var _binding: FragmentAddExerciseBinding? = null
    private val binding get() = _binding!!

    // lista per lo spinner (con "Seleziona..." in testa)
    private lateinit var gruppiMuscolari: List<String>

    // se null -> modalità CREAZIONE, se non null -> MODIFICA
    private var editingExercise: Exercise? = null

    private var selectedImageUri: String? = null
    private var selectedGifUri: String? = null

    private val exerciseDao by lazy {
        AppDatabase.getInstance(requireContext()).exerciseDao()
    }

    // PICKER immagine + permessi
    private val pickImage = registerForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri: Uri? ->
        uri ?: return@registerForActivityResult
        requireContext().contentResolver.takePersistableUriPermission(
            uri,
            Intent.FLAG_GRANT_READ_URI_PERMISSION
        )
        selectedImageUri = uri.toString()
        Glide.with(this).load(uri).into(binding.imagePreview)
        binding.textImagePlaceholder.visibility = View.GONE
        aggiornaRemoveButtonImage()
    }

    // PICKER gif + permessi
    private val pickGif = registerForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri: Uri? ->
        uri ?: return@registerForActivityResult
        requireContext().contentResolver.takePersistableUriPermission(
            uri,
            Intent.FLAG_GRANT_READ_URI_PERMISSION
        )
        selectedGifUri = uri.toString()
        Glide.with(this).asGif().load(uri).into(binding.gifPreview)
        binding.textGifPlaceholder.visibility = View.GONE
        aggiornaRemoveButtonGif()
    }

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FragmentAddExerciseBinding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        // capisco se sono in creazione o modifica
        val exerciseId = arguments?.getInt(ARG_EXERCISE_ID, -1) ?: -1
        val isEditMode = exerciseId > 0

        // titolo toolbar
        requireActivity().title =
            if (isEditMode) "Modifica esercizio" else "Nuovo esercizio"

        // Spinner gruppi muscolari
        gruppiMuscolari = listOf("Seleziona...") + MuscleGroups.ALL
        val spinnerAdapter = ArrayAdapter(
            requireContext(),
            android.R.layout.simple_spinner_dropdown_item,
            gruppiMuscolari
        )
        binding.spinnerGruppoMuscolare.adapter = spinnerAdapter

        // Text area descrizione: enable scroll
        val et = binding.editTextDescrizione
        et.isFocusable = true
        et.isFocusableInTouchMode = true
        et.isCursorVisible = true
        et.setTextIsSelectable(true)
        et.movementMethod = ScrollingMovementMethod()
        et.setOnTouchListener { v, e ->
            v.parent?.requestDisallowInterceptTouchEvent(true)
            if (e.action == MotionEvent.ACTION_UP || e.action == MotionEvent.ACTION_CANCEL) {
                v.parent?.requestDisallowInterceptTouchEvent(false)
            }
            false
        }

        ViewCompat.setOnApplyWindowInsetsListener(binding.root) { v, insets ->
            val ime = insets.getInsets(WindowInsetsCompat.Type.ime()).bottom
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars()).bottom
            v.updatePadding(bottom = max(ime, bars))
            insets
        }

        // Placeholder immagine / GIF -> pickers
        binding.imagePreview.setOnClickListener { pickImage.launch(arrayOf("image/*")) }
        binding.gifPreview.setOnClickListener { pickGif.launch(arrayOf("image/gif")) }

        // Pulsanti “X” rimozione
        binding.buttonDeleteImage.setOnClickListener {
            selectedImageUri = null
            binding.imagePreview.setImageResource(R.drawable.ic_add_photo)
            binding.textImagePlaceholder.visibility = View.VISIBLE
            aggiornaRemoveButtonImage()
        }
        binding.buttonDeleteGIF.setOnClickListener {
            selectedGifUri = null
            binding.gifPreview.setImageResource(R.drawable.ic_add_gif)
            binding.textGifPlaceholder.visibility = View.VISIBLE
            aggiornaRemoveButtonGif()
        }

        // Inizializza visibilità X
        aggiornaRemoveButtonImage()
        aggiornaRemoveButtonGif()

        // Mostra/nascondi campo riposo in base al gruppo (EXTRA -> nascosto)
        binding.spinnerGruppoMuscolare.onItemSelectedListener =
            object : AdapterView.OnItemSelectedListener {
                override fun onItemSelected(
                    parent: AdapterView<*>?, v: View?, position: Int, id: Long
                ) {
                    binding.textErrorGroup.visibility = View.GONE
                    val selectedGroup =
                        binding.spinnerGruppoMuscolare.selectedItem?.toString() ?: ""
                    val isExtra =
                        selectedGroup.equals(MuscleGroups.EXTRA, ignoreCase = true)
                    showRestField(!isExtra)
                    if (isExtra) {
                        binding.textErrorRiposo.visibility = View.GONE
                        binding.editTextTempoRiposo.text?.clear()
                    }
                }

                override fun onNothingSelected(parent: AdapterView<*>?) {}
            }

        // Bottoni
        binding.buttonAnnulla.setOnClickListener { findNavController().navigateUp() }
        binding.buttonSalva.setOnClickListener { salvaEsercizio() }

        // Se sono in modalità modifica, carico l'esercizio e popolo i campi
        if (isEditMode) {
            viewLifecycleOwner.lifecycleScope.launch(Dispatchers.IO) {
                val ex = exerciseDao.getExerciseById(exerciseId)
                if (ex == null) {
                    withContext(Dispatchers.Main) {
                        Toast.makeText(
                            requireContext(),
                            "Esercizio non trovato",
                            Toast.LENGTH_LONG
                        ).show()
                        findNavController().navigateUp()
                    }
                    return@launch
                }

                editingExercise = ex
                selectedImageUri = ex.imageUri
                selectedGifUri = ex.gifUri

                withContext(Dispatchers.Main) { bindExercise(ex) }
            }
        }
    }

    private fun bindExercise(ex: Exercise) = with(binding) {
        editTextNomeEsercizio.setText(ex.name)
        editTextDescrizione.setText(ex.description ?: "")

        // selezione gruppo muscolare (considerando "Seleziona..." in posizione 0)
        val idx = gruppiMuscolari.indexOf(ex.muscleGroup).takeIf { it >= 0 } ?: 0
        spinnerGruppoMuscolare.setSelection(idx)

        // riposo
        editTextTempoRiposo.setText(
            ex.restSeconds.takeIf { it > 0 }?.toString() ?: ""
        )
        textErrorRiposo.visibility = View.GONE

        // immagine
        if (!selectedImageUri.isNullOrBlank()) {
            Glide.with(this@AddExerciseFragment)
                .load(selectedImageUri)
                .into(imagePreview)
            textImagePlaceholder.visibility = View.GONE
            buttonDeleteImage.visibility = View.VISIBLE
        } else {
            imagePreview.setImageResource(R.drawable.ic_add_photo)
            textImagePlaceholder.visibility = View.VISIBLE
            buttonDeleteImage.visibility = View.GONE
        }

        // GIF
        if (!selectedGifUri.isNullOrBlank()) {
            Glide.with(this@AddExerciseFragment)
                .asGif()
                .load(selectedGifUri)
                .into(gifPreview)
            textGifPlaceholder.visibility = View.GONE
            buttonDeleteGIF.visibility = View.VISIBLE
        } else {
            gifPreview.setImageResource(R.drawable.ic_add_gif)
            textGifPlaceholder.visibility = View.VISIBLE
            buttonDeleteGIF.visibility = View.GONE
        }

        // aggiorna visibilità campo riposo in base al gruppo
        val group = spinnerGruppoMuscolare.selectedItem?.toString() ?: ""
        val isExtra = group.equals(MuscleGroups.EXTRA, ignoreCase = true)
        showRestField(!isExtra)
    }

    private fun salvaEsercizio() {
        val nome = binding.editTextNomeEsercizio.text.toString().trim()
        val gruppo = binding.spinnerGruppoMuscolare.selectedItem?.toString() ?: "Seleziona..."
        val descrizione = binding.editTextDescrizione.text.toString().trim()

        var valido = true

        // Nome
        if (nome.isEmpty()) {
            binding.editTextNomeEsercizio.error = "Campo obbligatorio"
            valido = false
        } else {
            binding.editTextNomeEsercizio.error = null
        }

        // Gruppo
        if (gruppo == "Seleziona...") {
            binding.textErrorGroup.visibility = View.VISIBLE
            valido = false
        } else {
            binding.textErrorGroup.visibility = View.GONE
        }

        // Descrizione
        if (descrizione.isEmpty()) {
            binding.editTextDescrizione.error = "Campo obbligatorio"
            valido = false
        } else {
            binding.editTextDescrizione.error = null
        }

        // Riposo: obbligatorio se NON EXTRA
        val requireRest = !gruppo.equals(MuscleGroups.EXTRA, ignoreCase = true)
        var restSeconds = 0
        if (requireRest) {
            val restStr =
                binding.editTextTempoRiposo.text?.toString()?.trim().orEmpty()
            val parsed = restStr.toIntOrNull()
            if (parsed == null || parsed < 0) {
                binding.textErrorRiposo.visibility = View.VISIBLE
                binding.textErrorRiposo.text =
                    "Inserire tempo di riposo (secondi)"
                valido = false
            } else {
                binding.textErrorRiposo.visibility = View.GONE
                restSeconds = parsed
            }
        } else {
            restSeconds = 0
            binding.textErrorRiposo.visibility = View.GONE
        }

        if (!valido) return

        val editing = editingExercise

        viewLifecycleOwner.lifecycleScope.launch(Dispatchers.IO) {
            if (editing == null) {
                // creazione esercizio
                val userExercise = Exercise(
                    name = nome,
                    imageUri = selectedImageUri,
                    gifUri = selectedGifUri,
                    muscleGroup = gruppo,
                    description = descrizione,
                    isUserCreated = true,
                    restSeconds = restSeconds
                )

                val newId = exerciseDao.insertExercise(userExercise)

                withContext(Dispatchers.Main) {
                    Toast.makeText(
                        requireContext(),
                        "Esercizio aggiunto con successo!",
                        Toast.LENGTH_SHORT
                    ).show()
                    setFragmentResult(
                        "exercise_added",
                        Bundle().apply { putLong("id", newId) }
                    )
                    findNavController().navigateUp()
                }
            } else {
                // modifica esercizio
                val updated = editing.copy(
                    name = nome,
                    imageUri = selectedImageUri,
                    gifUri = selectedGifUri,
                    muscleGroup = gruppo,
                    description = descrizione,
                    restSeconds = restSeconds.coerceAtLeast(0),
                    isUserCreated = true
                )

                exerciseDao.update(updated)

                withContext(Dispatchers.Main) {
                    Toast.makeText(
                        requireContext(),
                        "Esercizio aggiornato!",
                        Toast.LENGTH_SHORT
                    ).show()
                    setFragmentResult(
                        "exercise_updated",
                        Bundle().apply { putInt("id", updated.id ?: -1) }
                    )
                    findNavController().navigateUp()
                }
            }
        }
    }

    // Helpers visibilità / UI

    private fun showRestField(show: Boolean) {
        // Il parent è la LinearLayout orizzontale che contiene label + EditText
        (binding.editTextTempoRiposo.parent as? View)?.visibility =
            if (show) View.VISIBLE else View.GONE
        if (!show) binding.textErrorRiposo.visibility = View.GONE
    }

    fun aggiornaRemoveButtonImage() {
        binding.buttonDeleteImage.visibility =
            if (selectedImageUri != null) View.VISIBLE else View.GONE
    }

    fun aggiornaRemoveButtonGif() {
        binding.buttonDeleteGIF.visibility =
            if (selectedGifUri != null) View.VISIBLE else View.GONE
    }

    override fun onResume() {
        super.onResume()
        requireActivity().window.setSoftInputMode(
            android.view.WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
        )
    }

    override fun onPause() {
        super.onPause()
        // rimetti la modalità normale
        requireActivity().window.setSoftInputMode(
            android.view.WindowManager.LayoutParams.SOFT_INPUT_ADJUST_NOTHING
        )
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}