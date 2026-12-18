package com.example.fitallinproj

import android.content.Context
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentFactory
import androidx.fragment.app.testing.FragmentScenario
import androidx.navigation.Navigation
import androidx.navigation.testing.TestNavHostController
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.entity.DietEntryEntity
import com.example.fitallinproj.entity.Exercise
import com.example.fitallinproj.entity.Routine
import com.example.fitallinproj.entity.RoutineExerciseCrossRef
import com.example.fitallinproj.fragments.personal.ProfileFragment
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import java.io.IOException

@RunWith(AndroidJUnit4::class)
class ProfileFragmentInstrumentedTest {

    private lateinit var db: AppDatabase
    private lateinit var navController: TestNavHostController

    @Before
    fun setup() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        db = Room.inMemoryDatabaseBuilder(context, AppDatabase::class.java)
            .allowMainThreadQueries()
            .build()

        navController = TestNavHostController(context)

        // Inserisco dati fittizi nel Database
        runBlocking {
            val routineId = db.routineDao().insertRoutine(Routine(name = "Test Routine", description = "Descrizione di test")).toInt()
            val exerciseId = db.exerciseDao().insertExercise(Exercise(name = "Test Exercise", imageUri = null, gifUri = null, muscleGroup = "Test Group", description = "Descrizione di test", restSeconds = 30)).toInt()

            db.dietDao().insertFood(DietEntryEntity(dayName = "Lunedì", mealType = "Pranzo", foodName = "Test Food", foodQuantity = "100", unit = "g"))
            val xref = RoutineExerciseCrossRef(routineId = routineId, exerciseId = exerciseId, order = 1, sets = 4, reps = 10, dayIndex = 0)
            db.routineDao().insertRoutineExercise(xref)
        }
    }

    @After
    @Throws(IOException::class)
    fun closeDb() {
        db.close()
    }
    // Test: controllo che il database viene svuotato e che
    // il fragment navighi verso il fragment iniziale initialCheckFragment
    @Test
    fun resetAllData_clearsAllTablesAndNavigatesToLogin() {
        val fragmentFactory = object : FragmentFactory() {
            override fun instantiate(classLoader: ClassLoader, className: String): Fragment {
                return ProfileFragment(db)
            }
        }

        val scenario = FragmentScenario.launchInContainer(
            ProfileFragment::class.java,
            null,
            R.style.Theme_App_FitAllIn,
            fragmentFactory
        )

        scenario.onFragment { fragment ->
            navController.setGraph(R.navigation.root_graph)
            Navigation.setViewNavController(fragment.requireView(), navController)


            fragment.resetAllData()
        }


        runBlocking {
            assertTrue(db.dietDao().getAllFoodsTest().isEmpty())
            assertTrue(db.routineDao().getAllCrossRefsForTest().isEmpty())
        }


        assertEquals(R.id.initialCheckFragment, navController.currentDestination?.id)
    }
}
