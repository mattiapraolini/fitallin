package com.example.fitallinproj.fragments.personal

import android.content.Context
import android.os.Bundle
import android.view.*
import android.view.animation.AlphaAnimation
import android.view.inputmethod.EditorInfo
import android.widget.Toast
import androidx.fragment.app.Fragment
import androidx.lifecycle.Lifecycle
import androidx.navigation.fragment.findNavController
import com.example.fitallinproj.R
import com.example.fitallinproj.databinding.FragmentProfileBinding
import java.text.SimpleDateFormat
import java.util.*
import androidx.core.view.MenuHost
import androidx.core.view.MenuProvider
import androidx.appcompat.app.AlertDialog
import android.app.ActivityManager
import android.os.Build
import com.example.fitallinproj.database.AppDatabase

class ProfileFragment(private val dbForTest: AppDatabase? = null) : Fragment(R.layout.fragment_profile), MenuProvider {
    private lateinit var db: AppDatabase // per i test

    private var _binding: FragmentProfileBinding? = null
    private val binding get() = _binding!!

    private lateinit var menuHost: MenuHost
    private val prefsName = "profilePrefs"

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FragmentProfileBinding.inflate(inflater, container, false)
        db = dbForTest ?: AppDatabase.getInstance(requireContext()) // per i test
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)
        menuHost = requireActivity()
        menuHost.addMenuProvider(this, viewLifecycleOwner, Lifecycle.State.RESUMED)

        loadProfileData()

        // Rende cliccabile il nome per entrare in modalità modifica
        binding.profileNameTextView.setOnClickListener {
            animateFade(binding.profileNameTextView, binding.profileNameEdit)
            binding.profileNameEdit.requestFocus()
        }

        // Eliminazione profilo utente
        binding.deleteProfileButton.setOnClickListener {
            showResetConfirmationDialog()
        }

        // Quando si preme "Invio" (Done), salva e chiude l'edit
        binding.profileNameEdit.setOnEditorActionListener { _, actionId, _ ->
            if (actionId == EditorInfo.IME_ACTION_DONE) {
                saveNameAndExitEdit() // salva il nome e torna alla TextView

                // Chiude la tastiera
                val imm = requireContext().getSystemService(Context.INPUT_METHOD_SERVICE) as android.view.inputmethod.InputMethodManager
                imm.hideSoftInputFromWindow(binding.profileNameEdit.windowToken, 0)

                // Rimuove il focus dal campo di testo
                binding.profileNameEdit.clearFocus()
                true
            } else {
                false
            }
        }

        // Navigazioni come prima
        binding.editGenderIcon.setOnClickListener {
            val action =
                ProfileFragmentDirections.actionProfileFragmentToGenderFragment(isEditMode = true)
            findNavController().navigate(action)
        }

        binding.editAgeIcon.setOnClickListener {
            val action =
                ProfileFragmentDirections.actionProfileFragmentToAgeFragment(isEditMode = true)
            findNavController().navigate(action)
        }

        binding.editLifestyleIcon.setOnClickListener {
            val action =
                ProfileFragmentDirections.actionProfileFragmentToLifestyleFragment(isEditMode = true)
            findNavController().navigate(action)
        }
    }

    private fun saveNameAndExitEdit() {
        val newName = binding.profileNameEdit.text.toString().trim()
        binding.profileNameTextView.text =
            if (newName.isNotEmpty()) newName else getString(R.string.not_specified)

        // Salva in SharedPreferences
        val prefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)
        prefs.edit().putString("name", newName).apply()

        Toast.makeText(requireContext(), getString(R.string.profile_saved), Toast.LENGTH_SHORT)
            .show()

        // Torna alla visualizzazione del nome
        animateFade(binding.profileNameEdit, binding.profileNameTextView)
    }

    // Animazione fade in/out
    private fun animateFade(hideView: View, showView: View) {
        val fadeOut = AlphaAnimation(1f, 0f).apply {
            duration = 200
            fillAfter = true
        }
        val fadeIn = AlphaAnimation(0f, 1f).apply {
            duration = 200
            fillAfter = true
        }

        hideView.startAnimation(fadeOut)
        hideView.visibility = View.GONE

        showView.visibility = View.VISIBLE
        showView.startAnimation(fadeIn)
    }

    private fun loadProfileData() {
        val prefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)

        val name = prefs.getString("name", "") ?: ""
        binding.profileNameTextView.text =
            if (name.isNotEmpty()) name else getString(R.string.not_specified)
        binding.profileNameEdit.setText(name)

        val gender = prefs.getString("gender", "") ?: ""
        binding.genderTextView.text =
            if (gender.isNotEmpty()) gender else getString(R.string.not_specified)

        val dateOfBirthStr = prefs.getString("dateOfBirth", "") ?: ""
        binding.ageTextView.text = if (dateOfBirthStr.isNotEmpty())
            calculateAge(dateOfBirthStr).toString()
        else getString(R.string.not_specified)

        val lifestyle = prefs.getString("lifestyle", "") ?: ""
        binding.lifestyleTextView.text =
            if (lifestyle.isNotEmpty()) lifestyle else getString(R.string.not_specified)
    }


    private fun calculateAge(dateOfBirthStr: String): Int {
        val dob = try {
            val sdf = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault())
            sdf.parse(dateOfBirthStr)
        } catch (e: Exception) {
            null
        } ?: return 0

        val dobCalendar = Calendar.getInstance().apply { time = dob }
        val today = Calendar.getInstance()

        var age = today.get(Calendar.YEAR) - dobCalendar.get(Calendar.YEAR)
        if (today.get(Calendar.DAY_OF_YEAR) < dobCalendar.get(Calendar.DAY_OF_YEAR)) age--
        return age
    }

    // Mostrare dialog di conferma per accertare il "reset" dati del profilo
    private fun showResetConfirmationDialog() {
        AlertDialog.Builder(requireContext())
            .setTitle("Sei sicuro di voler cancellare completamente i dati relativi a questo profilo?")
            .setMessage("L'operazione è irreversibile, tutti i dati andranno persi e non saranno recuperabili.")
            .setPositiveButton("Conferma") { _, _ ->
                resetAllData()
            }
            .setNegativeButton("Annulla", null)
            .create()
            .show()
    }

    internal fun resetAllData() {
        // Vibrazione aptica
        val vibrator = requireContext().getSystemService(Context.VIBRATOR_SERVICE) as android.os.Vibrator
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(android.os.VibrationEffect.createOneShot(80, android.os.VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            vibrator.vibrate(80)
        }

        // Clear totale dei dati dell'app (API 19+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
            val activityManager = requireContext().getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            activityManager.clearApplicationUserData() // clearApplicationUserData -> API >=19
        } else {
            // Fallback manuale per versioni precedenti
            val profilePrefs = requireContext().getSharedPreferences(prefsName, Context.MODE_PRIVATE)
            profilePrefs.edit().clear().apply()

            val globalPrefs = requireContext().getSharedPreferences("user_prefs", Context.MODE_PRIVATE)
            globalPrefs.edit().clear().apply()

            val db = AppDatabase.getInstance(requireContext())
            Thread { db.clearAllTables() }.start()

            // Riavvia MainActivity manualmente
            val intent = requireActivity().intent
            requireActivity().finish()
            startActivity(intent)
        }
    }

    override fun onCreateMenu(menu: Menu, menuInflater: MenuInflater) {}
    override fun onMenuItemSelected(menuItem: MenuItem) = false

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}