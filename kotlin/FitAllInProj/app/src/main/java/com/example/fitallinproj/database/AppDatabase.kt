package com.example.fitallinproj.database

import android.annotation.SuppressLint
import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase
import androidx.room.TypeConverters
import androidx.sqlite.db.SupportSQLiteDatabase
import com.example.fitallinproj.dao.*
import com.example.fitallinproj.entity.*
import com.example.fitallinproj.util.Converters
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

@Database(
    entities = [
        Record::class,
        Exercise::class,
        Routine::class,
        RoutineExerciseCrossRef::class,
        UserPrefs::class,
        WorkoutLog::class,
        WorkoutPlan::class,
        Pasto::class,
        AcquaEntity:: class,
        DietEntryEntity::class,
        FreeActivityLog::class,
        ExerciseSession::class,
        ExerciseSetLog::class,
        WeightGoal::class
    ],
    version = 1,                // puoi aumentare se vuoi gestire migration
    exportSchema = false
)
@TypeConverters(Converters::class)
abstract class AppDatabase : RoomDatabase() {

    // DAO
    abstract fun recordDao(): RecordDao
    abstract fun exerciseDao(): ExerciseDao
    abstract fun routineDao(): RoutineDao
    abstract fun userDao(): UserDao
    abstract fun workoutDao(): WorkoutDao
    abstract fun planDao(): PlanDao
    abstract fun pastoDao(): PastoDao
    abstract fun dietDao(): DietDao
    abstract fun freeActivityDao(): FreeActivityDao
    abstract fun exerciseSessionDao(): ExerciseSessionDao
    abstract fun exerciseSetLogDao(): ExerciseSetLogDao
    abstract fun acquaDao(): AcquaDao
    abstract fun weightGoalDao(): WeightGoalDao

    companion object {
        @Volatile
        private var INSTANCE: AppDatabase? = null

        @SuppressLint("RestrictedApi")
        fun getInstance(context: Context): AppDatabase =
            INSTANCE ?: synchronized(this) {
                Room.databaseBuilder(
                    context.applicationContext,
                    AppDatabase::class.java,
                    "fitallin.db"
                )
                    .fallbackToDestructiveMigration()  // Evita crash se cambia lo schema
                    .addCallback(object : Callback() {
                        override fun onCreate(db: SupportSQLiteDatabase) {
                            super.onCreate(db)
                            CoroutineScope(Dispatchers.IO).launch {
                                val appContext = context.applicationContext
                                val exerciseDao = getInstance(appContext).exerciseDao()
                                val routineDao  = getInstance(appContext).routineDao()
                                SeedManager(appContext, exerciseDao, routineDao).seedAll()
                            }
                        }
                    })
                    .build()
                    .also { INSTANCE = it }
            }
    }
}
