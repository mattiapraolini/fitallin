package com.example.fitallinproj.helpers

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import kotlin.ranges.coerceAtLeast

class StepCounter(private val context: Context) : SensorEventListener {

    private var sensorManager: SensorManager? = null
    private var stepSensor: Sensor? = null

    private var isRunning = false
    private var stepsBeforeSession: Float? = null   // <- nullable baseline
    private var stepsCount: Int = 0
    private var listener: ((Int) -> Unit)? = null

    fun start(onStepUpdate: ((Int) -> Unit)? = null): Boolean {
        if (isRunning) return true

        listener = onStepUpdate
        val mgr = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return false
        sensorManager = mgr
        stepSensor = mgr.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) ?: return false

        // reset baseline e conteggio
        stepsBeforeSession = null
        stepsCount = 0

        isRunning = mgr.registerListener(
            this,
            stepSensor,
            SensorManager.SENSOR_DELAY_UI
        )
        return isRunning
    }

    fun stop() {
        sensorManager?.unregisterListener(this)
        isRunning = false
        listener = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        // processa SOLO gli eventi dello step counter
        if (event.sensor.type != Sensor.TYPE_STEP_COUNTER) return

        val total = event.values[0] // contatore totale da boot (float)

        //  inizializza la baseline al primo evento dopo start()
        if (stepsBeforeSession == null) {
            stepsBeforeSession = total
            return
        }

        val diff = (total - (stepsBeforeSession ?: 0f)).toInt().coerceAtLeast(0)
        if (diff != stepsCount) {
            stepsCount = diff
            listener?.invoke(stepsCount)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
}