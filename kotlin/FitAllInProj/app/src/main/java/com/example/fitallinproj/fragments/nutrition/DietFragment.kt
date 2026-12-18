package com.example.fitallinproj.fragments.nutrition

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.ContextCompat
import androidx.fragment.app.Fragment
import androidx.fragment.app.setFragmentResultListener
import androidx.lifecycle.lifecycleScope
import com.example.fitallinproj.R
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.DietEntryEntity
import com.example.fitallinproj.helpers.MacroCalculation
import com.example.fitallinproj.model.Alimento
import com.example.fitallinproj.model.Sezione
import com.google.gson.Gson
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Calendar

class DietFragment(private val dbForTest: AppDatabase? = null) : Fragment() { // <- utile per test
//class DietFragment : Fragment() {


    private lateinit var tvDayName: TextView
    private lateinit var btnPrevDay: ImageButton
    private lateinit var btnNextDay: ImageButton
    private lateinit var btnDietNotes: ImageButton

    private lateinit var btnAddBreakfastFood: ImageButton
    private lateinit var btnAddLunchFood: ImageButton
    private lateinit var btnAddDinnerFood: ImageButton

    private lateinit var breakfastItems: LinearLayout
    private lateinit var lunchItems: LinearLayout
    private lateinit var dinnerItems: LinearLayout

    private lateinit var addSnack: Button
    private lateinit var snackContainer: LinearLayout

    private lateinit var btnEditBreakfast: ImageButton
    private lateinit var btnEditLunch: ImageButton
    private lateinit var btnEditDinner: ImageButton

    private var foodsMap: Map<String, Alimento> = emptyMap()

    

    private val daysOfWeek = listOf(
        "Lunedì", "Martedì", "Mercoledì", "Giovedì",
        "Venerdì", "Sabato", "Domenica"
    )
    private var currentDayIndex = 0
    private lateinit var db: AppDatabase

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View? {
        val view = inflater.inflate(R.layout.fragment_diet, container, false)

        // Inizializzazione view
        tvDayName = view.findViewById(R.id.tvDayName)
        btnPrevDay = view.findViewById(R.id.btnPrevDay)
        btnNextDay = view.findViewById(R.id.btnNextDay)
        btnDietNotes = view.findViewById(R.id.btnDietNotes)

        btnAddBreakfastFood = view.findViewById(R.id.btnAddBreakfastFood)
        btnAddLunchFood = view.findViewById(R.id.btnAddLunchFood)
        btnAddDinnerFood = view.findViewById(R.id.btnAddDinnerFood)

        breakfastItems = view.findViewById(R.id.breakfastItems)
        lunchItems = view.findViewById(R.id.lunchItems)
        dinnerItems = view.findViewById(R.id.dinnerItems)

        addSnack = view.findViewById(R.id.addSnack)
        snackContainer = view.findViewById(R.id.snackContainer)

        val breakfastHeader = view.findViewById<LinearLayout>(R.id.breakfastHeader)
        val lunchHeader = view.findViewById<LinearLayout>(R.id.lunchHeader)
        val dinnerHeader = view.findViewById<LinearLayout>(R.id.dinnerHeader)

        btnEditBreakfast = createEditButton()
        btnEditLunch = createEditButton()
        btnEditDinner = createEditButton()

        breakfastHeader.addView(btnEditBreakfast, 1)
        lunchHeader.addView(btnEditLunch, 1)
        dinnerHeader.addView(btnEditDinner, 1)


        btnEditBreakfast.setOnClickListener { editMealTime("Colazione") }
        btnEditLunch.setOnClickListener { editMealTime("Pranzo") }
        btnEditDinner.setOnClickListener { editMealTime("Cena") }



//        db = AppDatabase.Companion.getInstance(requireContext())
        db = dbForTest ?: AppDatabase.getInstance(requireContext()) // <- utile per test




        loadAllFoods()

        // Imposta il giorno corrente all'apertura
        currentDayIndex = getTodayIndex()
        updateDay()

        // Gestione frecce con ciclo continuo
        btnPrevDay.setOnClickListener {
            currentDayIndex = (currentDayIndex - 1 + daysOfWeek.size) % daysOfWeek.size
            updateDay()
        }

        btnNextDay.setOnClickListener {
            currentDayIndex = (currentDayIndex + 1) % daysOfWeek.size
            updateDay()
        }

        // Aggiunta pasti principali
        btnAddBreakfastFood.setOnClickListener { askTimeThenOpenManuale("Colazione") }
        btnAddLunchFood.setOnClickListener { askTimeThenOpenManuale("Pranzo") }
        btnAddDinnerFood.setOnClickListener { askTimeThenOpenManuale("Cena") }

        // Note dieta
        btnDietNotes.setOnClickListener {
            val bottomSheet = DietNotesBottomSheet(dayName = daysOfWeek[currentDayIndex])
            bottomSheet.show(parentFragmentManager, "DietNotesBottomSheet")
        }



        // Ricezione risultato selezione alimento
        setFragmentResultListener("selectedFood") { _, bundle ->
            val foodName = bundle.getString("foodName") ?: return@setFragmentResultListener
            val mealType = bundle.getString("mealType") ?: "Colazione"

            val quantity = bundle.getString("foodQuantity") ?: return@setFragmentResultListener
            val unit = bundle.getString("unit") ?: "g"





            addFoodToMealWithTime(foodName, mealType, "--:--", quantity, unit
            )
        }

        // Bottoni per spuntini con selezione orario
        addSnack.setOnClickListener { addNewSnack() }
        return view
    }

    private fun getTodayIndex(): Int {
        return when (Calendar.getInstance().get(Calendar.DAY_OF_WEEK)) {
            Calendar.MONDAY -> 0
            Calendar.TUESDAY -> 1
            Calendar.WEDNESDAY -> 2
            Calendar.THURSDAY -> 3
            Calendar.FRIDAY -> 4
            Calendar.SATURDAY -> 5
            Calendar.SUNDAY -> 6
            else -> 0
        }
    }

    private fun updateDay() {
        tvDayName.text = daysOfWeek[currentDayIndex]

        val actualDayIndex = getTodayIndex()
        tvDayName.setTextColor(
            if (currentDayIndex == actualDayIndex)
                ContextCompat.getColor(requireContext(), R.color.textPrimary)
            else
                ContextCompat.getColor(requireContext(), R.color.black)
        )

        loadMealItems("Colazione")
        loadMealItems("Pranzo")
        loadMealItems("Cena")
        loadSnackItems()
        updateEditIcons()

    }


    private fun loadMealItems(mealType: String) {
        val container = when (mealType) {
            "Colazione" -> breakfastItems
            "Pranzo" -> lunchItems
            "Cena" -> dinnerItems
            else -> return
        }


        container.removeAllViews()

        lifecycleScope.launch(Dispatchers.IO) {
            val list = db.dietDao().getFoodsForMeal(daysOfWeek[currentDayIndex], mealType)

            withContext(Dispatchers.Main) {

                if (list.isNotEmpty()) {
                    val time = list.first().mealTime
                    if (!time.isNullOrEmpty()) {
                        updateMealHeaderTime(mealType, time)
                    }
                } else {
                    resetMealHeaderTime(mealType)
                }

                list.forEach { entry ->
                    val qtyString = entry.foodQuantity ?: "0"
                    val qtyVal = qtyString.toDoubleOrNull() ?: 0.0
                    val unit = entry.unit ?: "g"


                    val macros = MacroCalculation.calculateNutrition(
                        foodName = entry.foodName,
                        quantity = qtyVal,
                        unit = unit,
                        lookup = foodsMap
                    )


                    val itemLayout = LinearLayout(requireContext()).apply {
                        orientation = LinearLayout.HORIZONTAL
                        layoutParams = LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        )
                    }

                    val tv = TextView(requireContext()).apply {
                        text = "${entry.foodName} - $qtyString $unit | ${macros["kcal"]?.toInt()} Kcal | P: ${"%.1f".format(macros["proteine"])} | G: ${"%.1f".format(macros["grassi"])}| C: ${"%.1f".format(macros["carboidrati"])}"
                        textSize = 16f
                        setTextColor(ContextCompat.getColor(requireContext(), R.color.textPrimary))
                        layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
                    }

                    val btnRemove = ImageButton(requireContext()).apply {
                        setImageResource(R.drawable.remove_meal_ico)
                        background = null
                        imageTintList = ContextCompat.getColorStateList(requireContext(), R.color.primary_accent_variant)
                        setOnClickListener {
                            lifecycleScope.launch(Dispatchers.IO) {
                                db.dietDao().deleteFoodByName(
                                    day = daysOfWeek[currentDayIndex],
                                    meal = mealType,
                                    food = entry.foodName,
                                )
                                withContext(Dispatchers.Main) {
                                    container.removeView(itemLayout)
                                    updateEditIcons()

                                    if (container.childCount == 0) {
                                        resetMealHeaderTime(mealType)
                                    }
                                }
                            }
                        }
                    }

                    itemLayout.addView(tv)
                    itemLayout.addView(btnRemove)
                    container.addView(itemLayout)
                }

                updateEditIcons()
            }
        }
    }




    // Spuntini
    private fun addSnackToUI(snackName: String, firstFood: String, snackTime: String?, quantity: String, unit: String) {
        saveSnackToDB(firstFood, snackName, snackTime, quantity, unit)
    }


    private fun createSnackContainer(snackName: String): LinearLayout {
        val context = requireContext()
        val snackLayout = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { setMargins(0, 8, 0, 8) }
            setPadding(8, 8, 8, 8)
            tag = snackName
        }

        val headerLayout = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        val tvSnackTitle = TextView(context).apply {
            text = snackName
            textSize = 16f
            setTextColor(ContextCompat.getColor(context, R.color.black))
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        }

        val btnAddFood = ImageButton(context).apply {
            setImageResource(R.drawable.add_meal_ico)
            background = null
            imageTintList = ContextCompat.getColorStateList(requireContext(), R.color.primary_accent_variant)
            setOnClickListener {
                openSnackFoodSelection { foodName, quantity, unit ->

                    val qtyVal = quantity.toDoubleOrNull() ?: 0.0


                    MacroCalculation.calculateNutrition(
                        foodName = foodName,
                        quantity = qtyVal,
                        unit = unit,
                        lookup = foodsMap
                    )

                    saveSnackToDB(foodName, snackName, quantity = quantity, unit = unit)
                }
            }
        }

        headerLayout.addView(tvSnackTitle)
        headerLayout.addView(btnAddFood)

        val foodContainer = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
            tag = "foodContainer"
        }

        snackLayout.addView(headerLayout)
        snackLayout.addView(foodContainer)
        return snackLayout
    }

    private fun addFoodToSnack(
        snackLayout: LinearLayout,
        foodName: String,
        snackName: String,
        quantity: String, unit: String,kcal: Double, proteine: Double, grassi: Double, carboidrati: Double,
        saveToDb: Boolean = true
    ) {
        val context = requireContext()
        val foodContainer = snackLayout.findViewWithTag<LinearLayout>("foodContainer")

        val itemLayout = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { setMargins(0, 4, 0, 4) }
        }

        val tv = TextView(context).apply {
            text = "$foodName - $quantity $unit | ${kcal.toInt()} Kcal | P: ${"%.1f".format(proteine)} | G: ${"%.1f".format(grassi)}| C: ${"%.1f".format(carboidrati)}"
            textSize = 16f
            setTextColor(ContextCompat.getColor(context, R.color.black))
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        }

        val btnRemove = ImageButton(context).apply {
            setImageResource(R.drawable.remove_meal_ico)
            background = null
            imageTintList = ContextCompat.getColorStateList(requireContext(), R.color.primary_accent_variant)
            setOnClickListener {
                foodContainer.removeView(itemLayout)

                lifecycleScope.launch(Dispatchers.IO) {
                    db.dietDao().deleteSnackFood(daysOfWeek[currentDayIndex], snackName, foodName)
                }

                if (foodContainer.childCount == 0) {
                    snackContainer.removeView(snackLayout)
                    updateEditIcons()
                }

            }
        }

        itemLayout.addView(tv)
        itemLayout.addView(btnRemove)
        foodContainer.addView(itemLayout)

        if (saveToDb) saveSnackToDB(foodName, snackName, quantity = quantity, unit = unit)
    }

    private fun openSnackFoodSelection(
        snackType: String? = null,
        onFoodSelected: (String, String, String) -> Unit
    ) {
        val mealType = if (snackType != null) {
            "Spuntino $snackType"
        } else {
            "Spuntino"
        }

        val manualeFragment = NutHandbookFragment.newInstance(
            selectionMode = true,
            mealType = mealType
        )

        manualeFragment.show(parentFragmentManager, "NutHandbookFragment")

        parentFragmentManager.setFragmentResultListener("selectedFoodSnack", this) { _, bundle ->
            val foodName = bundle.getString("foodName") ?: ""
            val quantity = bundle.getString("foodQuantity") ?: "0"
            val unit = bundle.getString("unit") ?: "g"
            if (foodName.isNotEmpty()) {
                onFoodSelected(foodName, quantity, unit)
            }
        }
    }

    private fun saveSnackToDB(foodName: String, snackName: String, snackTime: String? = null, quantity: String, unit: String) {
        lifecycleScope.launch(Dispatchers.IO) {
            db.dietDao().insertFood(
                DietEntryEntity(
                    dayName = daysOfWeek[currentDayIndex],
                    mealType = "Spuntino",
                    foodName = foodName,
                    snackName = snackName,
                    snackTime = snackTime,
                    foodQuantity = quantity,
                    unit = unit,
                    mealTime = null
                )
            )

            withContext(Dispatchers.Main) {
                loadSnackItems()
            }
        }
    }

    private fun loadSnackItems() {
        snackContainer.removeAllViews()

        lifecycleScope.launch(Dispatchers.IO) {
            val list = db.dietDao().getFoodsForMeal(
                daysOfWeek[currentDayIndex],
                "Spuntino"
            )

            val grouped = list.groupBy { it.snackName ?: "" }

            withContext(Dispatchers.Main) {
                grouped.toList()
                    .sortedBy { (snackName, _) ->
                        val timePart = snackName.replace("Spuntino ", "").trim()
                        timePart
                    }
                    .forEach { (snackName, foods) ->
                        val snackLayout = createSnackContainer(snackName)

                        foods.forEach { entry ->
                            val qtyString = entry.foodQuantity ?: "0"
                            val qtyVal = qtyString.toDoubleOrNull() ?: 0.0
                            val unit = entry.unit ?: "g"

                            val macros = MacroCalculation.calculateNutrition(
                                foodName = entry.foodName,
                                quantity = qtyVal,
                                unit = unit,
                                lookup = foodsMap
                            )

                            addFoodToSnack(
                                snackLayout,
                                entry.foodName,
                                snackName,
                                quantity = qtyString,
                                unit = unit,
                                kcal = macros["kcal"] ?: 0.0,
                                proteine = macros["proteine"] ?: 0.0,
                                grassi = macros["grassi"] ?: 0.0,
                                carboidrati = macros["carboidrati"] ?: 0.0,
                                saveToDb = false
                            )
                        }

                        snackContainer.addView(snackLayout)
                    }
            }
        }
    }



    private fun askTimeThenOpenManuale(mealType: String) {
        val bottomSheet = DietNotesBottomSheet(
            dayName = daysOfWeek[currentDayIndex],
            isTimePickerMode = true
        )
        bottomSheet.show(childFragmentManager, "MealTimePicker")

        childFragmentManager.setFragmentResultListener("selectedSnackTime", viewLifecycleOwner) { _, bundle ->
            val time = bundle.getString("snackTime") ?: return@setFragmentResultListener


            val manualeFragment = NutHandbookFragment.newInstance(
                selectionMode = true,
                mealType = mealType
            )
            manualeFragment.show(parentFragmentManager, "NutHandbookFragment")

            parentFragmentManager.setFragmentResultListener("selectedFoodMain", this) { _, bundle2 ->
                val foodName = bundle2.getString("foodName") ?: return@setFragmentResultListener
                val quantity = bundle2.getString("foodQuantity") ?: return@setFragmentResultListener

                val unit = bundle2.getString("unit") ?: "g"


                addFoodToMealWithTime(foodName, mealType, time, quantity, unit
                )
            }
        }
    }

    private fun addFoodToMealWithTime(
        foodName: String,
        mealType: String,
        time: String,
        quantity: String,
        unit: String
    ) {

        updateMealHeaderTime(mealType, time)

        lifecycleScope.launch(Dispatchers.IO) {

            db.dietDao().insertFood(
                DietEntryEntity(
                    dayName = daysOfWeek[currentDayIndex],
                    mealType = mealType,
                    foodName = foodName,
                    mealTime = time,
                    foodQuantity = quantity,
                    unit = unit,
                    snackTime = null
                )
            )


            withContext(Dispatchers.Main) {
                loadMealItems(mealType)
                updateEditIcons()
            }
        }
    }


    private fun addNewSnack() {
        val bottomSheet = DietNotesBottomSheet(
            dayName = daysOfWeek[currentDayIndex],
            isTimePickerMode = true
        )
        bottomSheet.show(childFragmentManager, "SnackTimePicker")

        childFragmentManager.setFragmentResultListener("selectedSnackTime", viewLifecycleOwner) { _, bundle ->
            val time = bundle.getString("snackTime") ?: return@setFragmentResultListener
            val snackName = "Spuntino $time"

            openSnackFoodSelection { foodName, quantity, unit ->

                val qtyVal = quantity.toDoubleOrNull() ?: 0.0
                MacroCalculation.calculateNutrition(
                    foodName = foodName,
                    quantity = qtyVal,
                    unit = unit,
                    lookup = foodsMap
                )


                addSnackToUI(
                    snackName = snackName,
                    firstFood = foodName,
                    snackTime = time,
                    quantity = quantity,
                    unit = unit
                )
            }
        }

    }

    private fun updateMealHeaderTime(mealType: String, time: String) {
        val tvHeader = when (mealType) {
            "Colazione" -> view?.findViewById<TextView>(R.id.tvBreakfastTitle)
            "Pranzo" -> view?.findViewById<TextView>(R.id.tvLunchTitle)
            "Cena" -> view?.findViewById<TextView>(R.id.tvDinnerTitle)
            else -> null
        }

        tvHeader?.text = "$mealType $time"



    }

    private fun checkMealsForSnackButton() {
        val breakfastHasFood = breakfastItems.childCount > 0
        val lunchHasFood = lunchItems.childCount > 0
        val dinnerHasFood = dinnerItems.childCount > 0

        addSnack.visibility = if (breakfastHasFood && lunchHasFood && dinnerHasFood)
            View.VISIBLE else View.INVISIBLE
    }

    private fun createEditButton(): ImageButton {
        return ImageButton(requireContext()).apply {
            setImageResource(R.drawable.baseline_edit_24)
            background = null
            visibility = View.GONE
            imageTintList = ContextCompat.getColorStateList(requireContext(), R.color.primary_accent_variant)
        }
    }

    private fun updateEditIcons() {
        btnEditBreakfast.visibility =
            if (breakfastItems.childCount > 0) View.VISIBLE else View.GONE

        btnEditLunch.visibility =
            if (lunchItems.childCount > 0) View.VISIBLE else View.GONE

        btnEditDinner.visibility =
            if (dinnerItems.childCount > 0) View.VISIBLE else View.GONE

        checkMealsForSnackButton()
    }

    private fun editMealTime(mealType: String) {
        val bottomSheet = DietNotesBottomSheet(
            dayName = daysOfWeek[currentDayIndex],
            isTimePickerMode = true
        )
        bottomSheet.show(childFragmentManager, "EditMealTimePicker")

        childFragmentManager.setFragmentResultListener("selectedSnackTime", viewLifecycleOwner) { _, bundle ->
            val newTime = bundle.getString("snackTime") ?: return@setFragmentResultListener

            lifecycleScope.launch(Dispatchers.IO) {

                db.dietDao().updateMealTime(
                    day = daysOfWeek[currentDayIndex],
                    meal = mealType,
                    newTime = newTime
                )

                withContext(Dispatchers.Main) {
                    updateMealHeaderTime(mealType, newTime)
                    loadMealItems(mealType)
                }
            }
        }
    }

    private fun resetMealHeaderTime(mealType: String) {
        val tvHeader = when (mealType) {
            "Colazione" -> view?.findViewById<TextView>(R.id.tvBreakfastTitle)
            "Pranzo" -> view?.findViewById<TextView>(R.id.tvLunchTitle)
            "Cena" -> view?.findViewById<TextView>(R.id.tvDinnerTitle)
            else -> null
        }
        tvHeader?.text = mealType
    }



    private fun loadAllFoods() {
        try {
            val jsonString = requireContext().assets.open("aliments.json")
                .bufferedReader()
                .use { it.readText() }

            val sezioni = Gson().fromJson(jsonString, Array<Sezione>::class.java).toList()
            val allFoodsList = sezioni.flatMap { it.alimenti }
            foodsMap = allFoodsList.associateBy { it.nome }

        } catch (e: Exception) {
            e.printStackTrace()
            foodsMap = emptyMap()
        }
    }

}

