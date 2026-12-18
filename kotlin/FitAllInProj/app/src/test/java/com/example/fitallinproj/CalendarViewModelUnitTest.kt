package com.example.fitallinproj
// CalendarViewModel
// Sto testando la funzione che si trova nel CalendarViewModel
// denominata buildCells



import com.example.fitallinproj.viewmodel.CalendarViewModel
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.dao.*
import com.example.fitallinproj.util.MainDispatcherRule
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.test.*
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.mockito.kotlin.*
import java.time.*

@OptIn(ExperimentalCoroutinesApi::class)
class CalendarViewModelUnitTest {

    @get:Rule
    val dispatcherRule = MainDispatcherRule()

    private lateinit var db: AppDatabase
    private lateinit var userDao: UserDao
    private lateinit var routineDao: RoutineDao
    private lateinit var planDao: PlanDao
    private lateinit var workoutDao: WorkoutDao

    private lateinit var viewModel: CalendarViewModel

    @Before
    fun setup() {
        runBlocking {
            db = mock()
            userDao = mock()
            routineDao = mock()
            planDao = mock()
            workoutDao = mock()

            whenever(db.userDao()).thenReturn(userDao)
            whenever(db.routineDao()).thenReturn(routineDao)
            whenever(db.planDao()).thenReturn(planDao)
            whenever(db.workoutDao()).thenReturn(workoutDao)

            whenever(userDao.getPrefs()).thenReturn(null)
            whenever(planDao.getPlansBetween(any(), any())).thenReturn(emptyList())
            whenever(workoutDao.logsBetween(any(), any())).thenReturn(emptyList())

            viewModel = CalendarViewModel(db)
        }
    }

    // Test: controllo che loadMonth() crei correttamente le celle del calendario

    @Test
    fun `loadMonth genera celle corrette secondo leading trailing`() = runTest {
        val month = YearMonth.of(2025, 1) // Gennaio 2025

        viewModel.loadMonth(month)
        advanceUntilIdle()
        val days = viewModel.days.value
        // Calcolo quante caselle vuote ci devono essere prima e dopo il mese
        // Esempio: 1 Gennaio 2025 parte da Mercoledì
        // Servono 2 caselle vuote -> Lun e Mar
        val firstOfMonth = month.atDay(1)
        val lastOfMonth = month.atEndOfMonth()
        fun offsetMonday(dow: DayOfWeek) = (dow.value + 6) % 7
        val leading = offsetMonday(firstOfMonth.dayOfWeek)
        val trailing = (7 - ((offsetMonday(lastOfMonth.dayOfWeek) + 1) % 7)) % 7
        val expectedSize = leading + month.lengthOfMonth() + trailing

        // Verifiche
        // Controllo che il numero di celle dei giorni (incluso i giorni vuoti) sia corretto
        assertEquals(expectedSize, days.size)

        // Ci devono essere esattemente 31 giorni del mese corrente
        assertEquals(month.lengthOfMonth(), days.count { it.inMonth })

        // Controllo che la prima cella deve iniziare di Lunedì e l'ultima cella di Domenica
        assertEquals(DayOfWeek.MONDAY, days.first().date!!.dayOfWeek)
        assertEquals(DayOfWeek.SUNDAY, days.last().date!!.dayOfWeek)
    }
}
