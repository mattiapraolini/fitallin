package com.example.fitallinproj.views

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.util.AttributeSet
import android.view.View

class BmiBarView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : View(context, attrs, defStyleAttr) {

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val indicatorPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val rect = RectF()

    var bmi: Float = 0f
        set(value) {
            field = value
            invalidate() // ridisegna la barra quando il BMI cambia
        }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)

        val width = width.toFloat()
        val height = height.toFloat()
        val minBmi = 10f
        val maxBmi = 40f

        // Fasce di colore e proporzioni
        val segments = listOf(
            Pair(18.5f, Color.BLUE),   // sottopeso
            Pair(24.9f, Color.GREEN),  // normale
            Pair(29.9f, Color.YELLOW), // sovrappeso
            Pair(34.9f, Color.RED),    // obeso
            Pair(maxBmi, Color.MAGENTA) // obeso grave
        )

        var startX = 0f
        for ((bmiLimit, color) in segments) {
            val endX = ((bmiLimit - minBmi) / (maxBmi - minBmi) * width).coerceAtMost(width)
            paint.color = color
            rect.set(startX, 0f, endX, height)
            canvas.drawRect(rect, paint)
            startX = endX
        }

        // Disegna l’indicatore del BMI
        val indicatorX = ((bmi - minBmi) / (maxBmi - minBmi) * width).coerceIn(0f, width)
        indicatorPaint.color = Color.BLACK
        indicatorPaint.strokeWidth = 6f
        canvas.drawLine(indicatorX, 0f, indicatorX, height, indicatorPaint)
    }
}
