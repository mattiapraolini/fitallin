package com.example.fitallinproj

import android.content.Context
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentFactory
import androidx.fragment.app.testing.launchFragmentInContainer
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.espresso.Espresso.onView
import androidx.test.espresso.action.ViewActions.click
import androidx.test.espresso.assertion.ViewAssertions.doesNotExist
import androidx.test.espresso.assertion.ViewAssertions.matches
import androidx.test.espresso.matcher.ViewMatchers.*
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.DietEntryEntity
import com.example.fitallinproj.fragments.nutrition.DietFragment
import kotlinx.coroutines.runBlocking
import org.hamcrest.CoreMatchers.allOf
import org.hamcrest.CoreMatchers.containsString
import org.junit.After
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import java.io.IOException
import java.util.Calendar




@RunWith(AndroidJUnit4::class)
class DietFragmentInstrumentedTest {

    private lateinit var db: AppDatabase
    private val daysOfWeek = listOf("Lunedì", "Martedì", "Mercoledì", "Giovedì", "Venerdì", "Sabato", "Domenica")

    @Before
    fun createDb() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        // Usiamo un database in-memory per non intaccare quello reale del dispositivo
        db = Room.inMemoryDatabaseBuilder(context, AppDatabase::class.java)
            .allowMainThreadQueries()
            .build()
    }

    @After
    @Throws(IOException::class)
    fun closeDb() {
        db.close()
    }

    private fun getTodayDayName(): String {
        val todayIndex = when (Calendar.getInstance().get(Calendar.DAY_OF_WEEK)) {
            Calendar.MONDAY -> 0
            Calendar.TUESDAY -> 1
            Calendar.WEDNESDAY -> 2
            Calendar.THURSDAY -> 3
            Calendar.FRIDAY -> 4
            Calendar.SATURDAY -> 5
            Calendar.SUNDAY -> 6
            else -> 0
        }
        return daysOfWeek[todayIndex]
    }




    @Test
    fun onLaunch_displaysExistingMealsInCorrectSections() {
        // Inserisco due alimenti per il giorno corrente in sezioni diverse
        val today = getTodayDayName()
        runBlocking {
            db.dietDao().insertFood(DietEntryEntity(dayName = today, mealType = "Pranzo", foodName = "Pollo alla griglia", foodQuantity = "150", unit = "g"))
            db.dietDao().insertFood(DietEntryEntity(dayName = today, mealType = "Cena", foodName = "Salmone al forno", foodQuantity = "200", unit = "g"))
        }


        val fragmentFactory = object : FragmentFactory() {
            override fun instantiate(classLoader: ClassLoader, className: String): Fragment {
                return DietFragment(db)
            }
        }

        launchFragmentInContainer<DietFragment>(
            factory = fragmentFactory,
            themeResId = R.style.Theme_FitAllIn
        )


        onView(allOf(withText(containsString("Pollo alla griglia")), isDescendantOfA(withId(R.id.lunchItems))))
            .check(matches(isDisplayed()))


        onView(allOf(withText(containsString("Salmone al forno")), isDescendantOfA(withId(R.id.dinnerItems))))
            .check(matches(isDisplayed()))

        // Verifico che la colazione sia vuota
        onView(allOf(withText(containsString("Pollo")), isDescendantOfA(withId(R.id.breakfastItems))))
            .check(doesNotExist())
    }


    @Test
    fun removeMealButton_removesItemFromUIAndDatabase() {
        // Inserisco un alimento da rimuovere
        val today = getTodayDayName()
        val foodToRemove = DietEntryEntity(dayName = today, mealType = "Colazione",
            foodName = "Latte e cereali", foodQuantity = "100", unit = "g")
        runBlocking {
            db.dietDao().insertFood(foodToRemove)
        }


        val fragmentFactory = object : FragmentFactory() {
            override fun instantiate(classLoader: ClassLoader, className: String): Fragment {
                return DietFragment(db)
            }
        }


        launchFragmentInContainer<DietFragment>(
            factory = fragmentFactory,
            themeResId = R.style.Theme_FitAllIn
        )


        // Controllo che l'alimento sia visibile prima della rimozione
        onView(withText(containsString("Latte e cereali"))).check(matches(isDisplayed()))

        // Click sul pulsante di rimozione
        onView(
            allOf(
                withParent(hasDescendant(withText(containsString("Latte e cereali")))),
                isAssignableFrom(android.widget.ImageButton::class.java)
            )
        ).perform(click())

        // Verifico che l'alimento non sia più visibile
        onView(withText(containsString("Latte e cereali"))).check(doesNotExist())

        // Verifico che l'alimento sia stato cancellato dal database
        runBlocking {
            val foodsInBreakfast = db.dietDao().getFoodsForMeal(today, "Colazione")
            assertTrue(
                "Il database dovrebbe essere vuoto per la colazione",
                foodsInBreakfast.isEmpty()
            )
        }
    }
}
