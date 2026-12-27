package com.example.fitallinproj

import android.os.Bundle
import android.os.SystemClock
import android.view.View
import androidx.activity.enableEdgeToEdge
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.widget.Toolbar
import androidx.core.content.ContextCompat
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.lifecycle.ViewModelProvider
import androidx.navigation.NavController
import androidx.navigation.findNavController
import androidx.navigation.fragment.NavHostFragment
import androidx.navigation.ui.AppBarConfiguration
import androidx.navigation.ui.setupWithNavController
import com.example.fitallinproj.database.AppDatabase
import com.example.fitallinproj.repository.GoalRepository
import com.example.fitallinproj.repository.RecordRepository
import com.example.fitallinproj.viewmodel.RecordViewModel
import com.example.fitallinproj.viewmodel.RecordViewModelFactory
import com.google.android.material.bottomnavigation.BottomNavigationView
import com.example.fitallinproj.viewmodel.GoalViewModel
import com.example.fitallinproj.viewmodel.GoalViewModelFactory

class MainActivity : AppCompatActivity() {

    private lateinit var appBarConfiguration: AppBarConfiguration
    private lateinit var navController: NavController
    private lateinit var navHostFragment: NavHostFragment
    private lateinit var toolbar: Toolbar
    private lateinit var bottomNavView: BottomNavigationView
    lateinit var recordViewModel: RecordViewModel
    lateinit var goalViewModel: GoalViewModel
    private var splashStartTime: Long = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        // Registra l'inizio dello splash
        splashStartTime = SystemClock.uptimeMillis()

        // Installa splash screen per Android 12+
        val splashScreen = installSplashScreen()

        // Mantieni splash per almeno 3 secondi
        splashScreen.setKeepOnScreenCondition {
            val elapsed = SystemClock.uptimeMillis() - splashStartTime
            elapsed < 3000
        }

        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContentView(R.layout.activity_main)

        setupViewModel()

        toolbar = findViewById(R.id.toolBar)
        setSupportActionBar(toolbar) //impostata l'App Bar

        bottomNavView = findViewById(R.id.bottomNav)
        navHostFragment = supportFragmentManager.findFragmentById(R.id.nav_host_fragment) as NavHostFragment
        navController = navHostFragment.navController

        appBarConfiguration = AppBarConfiguration(
            setOf(
                R.id.homeFragment,
                R.id.workoutFragment,
                R.id.nutritionFragment,
                R.id.statsFragment
            )
        )

        toolbar.setupWithNavController(navController, appBarConfiguration)

        bottomNavView.setupWithNavController(navController)

        navController.addOnDestinationChangedListener { _, destination, _ ->
            // Mostra/Nasconde Toolbar
            toolbar.visibility = if (
                destination.id == R.id.initialCheckFragment ||
                destination.id == R.id.genderFragment ||
                destination.id == R.id.ageFragment ||
                destination.id == R.id.lifestyleFragment ||
                destination.id == R.id.confirmStepFragment
            ) View.GONE else View.VISIBLE

            // Mostra/Nasconde BottomNav
            bottomNavView.visibility = if (
                destination.id == R.id.homeFragment ||
                destination.id == R.id.workoutFragment ||
                destination.id == R.id.nutritionFragment ||
                destination.id == R.id.statsFragment
            ) View.VISIBLE else View.GONE
        }

        // serve per obbligare il ritorno a WorkoutFragment da SchedeFragment
        toolbar.setNavigationOnClickListener {
            val current = navController.currentDestination?.id

            if (current == R.id.schedeFragment) {
                // Se WorkoutFragment è nello stack, torna lì
                val popped = navController.popBackStack(R.id.workoutFragment, false)

                if (!popped) {
                    // Se non è nello stack, naviga e "pulisciti" lo stack
                    navController.navigate(
                        R.id.workoutFragment,
                        null,
                        androidx.navigation.NavOptions.Builder()
                            .setLaunchSingleTop(true)
                            .setPopUpTo(navController.graph.startDestinationId, false)
                            .build()
                    )
                }
            } else {
                navController.navigateUp()
            }
        }

        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.main)) { v, insets ->
            val systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars())
            v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom)
            insets
        }
    }

    // Metodo per inizializzare viewModel area personale
    private fun setupViewModel() {
        val db = AppDatabase.getInstance(applicationContext)

        val recordRepository = RecordRepository(db)
        val goalRepository = GoalRepository(db.weightGoalDao())

        val recordFactory = RecordViewModelFactory(application, recordRepository)
        recordViewModel = ViewModelProvider(this, recordFactory)[RecordViewModel::class.java]

        goalViewModel = ViewModelProvider(this, GoalViewModelFactory(goalRepository))
            .get(GoalViewModel::class.java)
        
    }

}
