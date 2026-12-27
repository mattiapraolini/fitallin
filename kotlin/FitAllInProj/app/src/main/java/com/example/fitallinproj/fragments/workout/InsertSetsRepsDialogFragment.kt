package com.example.fitallinproj.fragments.workout

import android.app.Dialog
import android.content.DialogInterface
import android.os.Bundle
import androidx.appcompat.app.AlertDialog
import androidx.core.os.bundleOf
import androidx.core.widget.doOnTextChanged
import com.example.fitallinproj.R
import com.google.android.material.bottomsheet.BottomSheetDialogFragment
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import kotlin.apply
import kotlin.text.orEmpty
import kotlin.text.replace
import kotlin.text.toInt
import kotlin.text.toRegex
import kotlin.text.trim
import kotlin.to

class InsertSetsRepsDialogFragment : BottomSheetDialogFragment() {

    companion object {
        const val REQ_KEY = "insert_sets_reps_request"
        const val RES_SETS = "res_sets"
        const val RES_REPS = "res_reps"
        private const val ARG_IS_EXTRA = "arg_is_extra"
        private const val ARG_TITLE = "arg_title"
        private const val ARG_PREFILL = "arg_prefill" // es. "4x10"

        fun newInstance(
            title: String = "Serie × Ripetizioni",
            prefill: String = "4x10",
            isExtra: Boolean = false
        ) = InsertSetsRepsDialogFragment().apply {
            arguments = bundleOf(
                ARG_TITLE to title,
                ARG_PREFILL to prefill,
                ARG_IS_EXTRA to isExtra
            )
        }
    }


    override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
        val ctx = requireContext()
        val view = layoutInflater.inflate(R.layout.dialog_sets_reps, null, false)
        val et =
            view.findViewById<TextInputEditText>(R.id.etSetsReps)
        et.setText(requireArguments().getString(ARG_PREFILL, "4x10"))
        val isExtra = requireArguments().getBoolean(ARG_IS_EXTRA, false)
        if(isExtra){
            et.setText("N/D")
            et.isEnabled = false
        } else {
            et.setText(requireArguments().getString(ARG_PREFILL, "4x10"))
        }

        val dialog = MaterialAlertDialogBuilder(ctx)
            .setTitle(requireArguments().getString(ARG_TITLE, "Serie × Ripetizioni"))
            .setView(view)
            .setNegativeButton("Annulla", null)
            .setPositiveButton("Conferma", null) // listener custom in onStart per non auto-chiudere
            .create()

        return dialog
    }

    override fun onStart() {
        super.onStart()
        val d = dialog as? AlertDialog ?: return
        val et =
            d.findViewById<TextInputEditText>(R.id.etSetsReps)
        val til = et?.parent?.parent as? TextInputLayout
        val isExtra = requireArguments().getBoolean(ARG_IS_EXTRA, false)
        if(isExtra){
            d.getButton(DialogInterface.BUTTON_POSITIVE)?.setOnClickListener {
                parentFragmentManager.setFragmentResult(
                    REQ_KEY, bundleOf(
                        RES_SETS to 0,
                        RES_REPS to 0
                    )
                )
                dismiss()
            }
            return
        }

        fun normalize(raw: String): String =
            raw.replace('X', 'x')
                .replace('×', 'x')
                .replace("*", "x")
                .replace("\\s+".toRegex(), "") // rimuovi tutti gli spazi
                .trim()

        val rx = Regex("""^(\d{1,2})x(\d{1,3})$""")  // es: 4x10

        // Validazione live
        et?.doOnTextChanged { txt, _, _, _ ->
            val t = normalize(txt?.toString().orEmpty())
            til?.error = if (rx.matchEntire(t) == null) "Formato valido: 4x10" else null
        }

        // Click su Conferma
        d.getButton(DialogInterface.BUTTON_POSITIVE)?.setOnClickListener {
            val t = normalize(et?.text?.toString().orEmpty())
            val m = rx.matchEntire(t)
            if (m == null) {
                til?.error = "Formato valido: 4x10"
                return@setOnClickListener
            }
            til?.error = null
            val sets = m.groupValues[1].toInt()
            val reps = m.groupValues[2].toInt()

            parentFragmentManager.setFragmentResult(
                REQ_KEY, bundleOf(RES_SETS to sets, RES_REPS to reps)
            )
            dismiss()
        }
    }
}