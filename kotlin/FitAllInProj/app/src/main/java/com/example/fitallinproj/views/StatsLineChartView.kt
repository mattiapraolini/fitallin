package com.example.fitallinproj.views

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.util.AttributeSet
import android.view.MotionEvent
import android.view.View
import androidx.core.content.ContextCompat
import com.example.fitallinproj.R
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.log10
import kotlin.math.pow
import kotlin.math.sqrt

class StatsLineChartView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null
) : View(context, attrs) {

    enum class ChartType { BMI, WEIGHT, MAX, CALORIES, DURATION, DISTANCE }

    private val points = mutableListOf<Pair<String, Float>>()
    private var chartType: ChartType = ChartType.BMI

    // posizioni (x,y) dei punti sul canvas, calcolate in onDraw
    private val pointPositions = mutableListOf<Pair<Float, Float>>()
    private var selectedIndex: Int? = null

    private val paintLine = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
    }
    private val paintPoint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.FILL
    }

    // testo asse Y
    private val paintTextY = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.DKGRAY
        textSize = 10f.dpToPx(context)
        textAlign = Paint.Align.RIGHT
    }

    // testo etichette X / messaggi centrali
    private val paintTextX = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.DKGRAY
        textSize = 10f.dpToPx(context)
        textAlign = Paint.Align.CENTER
    }

    // assi
    private val paintAxis = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#55000000")
        strokeWidth = 1f.dpToPx(context)
        style = Paint.Style.STROKE
    }

    // griglia
    private val paintGrid = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#22000000")
        strokeWidth = 1f.dpToPx(context)
        style = Paint.Style.STROKE
    }

    private val paintBackground = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = ContextCompat.getColor(context, R.color.surface)
        style = Paint.Style.FILL
    }

    // tooltip
    private val paintTooltipBg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.BLACK
        alpha = 210
        style = Paint.Style.FILL
    }
    private val paintTooltipText = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        textSize = 11f.dpToPx(context)
        textAlign = Paint.Align.LEFT
    }
    private val tooltipRect = RectF()
    private val tooltipPadding = 6f.dpToPx(context)
    private val tooltipRadius = 6f.dpToPx(context)

    // padding interno grafico
    private val paddingLeft = 40f.dpToPx(context)
    private val paddingRight = 16f.dpToPx(context)
    private val paddingTop = 16f.dpToPx(context)
    private val paddingBottom = 36f.dpToPx(context)

    // Linea e punto in dp
    private val lineWidthDp = 2f
    private val pointRadiusDp = 4f
    private val touchRadius = 16f.dpToPx(context)   // distanza massima per selezionare un punto

    fun setChartData(type: ChartType, data: List<Pair<String, Float>>) {
        chartType = type
        points.clear()
        points.addAll(data)
        pointPositions.clear()
        selectedIndex = null

        val color = ContextCompat.getColor(context, R.color.textPrimary)
        paintLine.color = color
        paintPoint.color = color
        paintLine.strokeWidth = lineWidthDp.dpToPx(context)

        invalidate()
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val desiredHeight = 250.dpToPx(context)
        val height = resolveSize(desiredHeight, heightMeasureSpec)
        super.onMeasure(widthMeasureSpec, MeasureSpec.makeMeasureSpec(height, MeasureSpec.EXACTLY))
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)

        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paintBackground)

        if (points.isEmpty()) {
            val message = "Nessun dato disponibile"
            canvas.drawText(message, width / 2f, height / 2f, paintTextX)
            return
        }

        val targetIndex = points.indexOfFirst { it.first.startsWith("TARGET_") }
        val n = points.size

        val w = width.toFloat()
        val h = height.toFloat()

        val left = paddingLeft
        val right = w - paddingRight
        val top = paddingTop
        val bottom = h - paddingBottom

        val chartWidth = right - left
        val chartHeight = bottom - top

        // scala Y
        val values = points.map { it.second.coerceAtLeast(0f) }
        var minY = 0f
        var maxY = values.maxOrNull() ?: 0f
        if (maxY <= 0f) maxY = 1f

        if (chartType == ChartType.BMI) {
            minY = 10f
            maxY = maxOf(maxY, 40f)
        }

        val rawRange = maxY - minY
        val step = niceInterval(rawRange)
        val axisMin = floor(minY / step) * step
        val axisMax = ceil(maxY / step) * step
        val rangeY = (axisMax - axisMin).takeIf { it > 0f } ?: 1f
        val scaleY = chartHeight / rangeY

        // griglia + etichette Y
        var v = axisMin
        while (v <= axisMax + 0.0001f) {
            val y = bottom - (v - axisMin) * scaleY
            canvas.drawLine(left, y, right, y, paintGrid)
            val label = formatYLabel(v)
            canvas.drawText(
                label,
                left - 6f.dpToPx(context),
                y + paintTextY.textSize / 3f,
                paintTextY
            )
            v += step
        }

        // assi
        canvas.drawLine(left, top, left, bottom, paintAxis)
        canvas.drawLine(left, bottom, right, bottom, paintAxis)

        // fasce BMI
        if (chartType == ChartType.BMI) {
            val minBmi = 10f
            val segments = listOf(
                18.5f to Color.BLUE,
                24.9f to Color.GREEN,
                29.9f to Color.YELLOW,
                34.9f to Color.RED,
                axisMax to Color.MAGENTA
            )

            var previous = minBmi
            for ((bmi, color) in segments) {
                val v1 = previous.coerceAtLeast(axisMin)
                val v2 = bmi.coerceAtMost(axisMax)
                if (v2 <= axisMin || v1 >= axisMax) {
                    previous = bmi
                    continue
                }
                val yTop = bottom - (v2 - axisMin) * scaleY
                val yBottom = bottom - (v1 - axisMin) * scaleY
                val bandPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    this.color = color
                    alpha = 40
                    style = Paint.Style.FILL
                }
                canvas.drawRect(left, yTop, right, yBottom, bandPaint)
                previous = bmi
            }
        }

        // punti + linee
        pointPositions.clear()
        val pointRadius = pointRadiusDp.dpToPx(context)
        val scaleX = if (n <= 1) 0f else chartWidth / (n - 1)
        val showEvery = when {
            n <= 4 -> 1
            n <= 8 -> 2
            else -> (n / 4).coerceAtLeast(1)
        }

        var lastX = 0f
        var lastY = 0f

        for ((index, pair) in points.withIndex()) {
            val x = if (n <= 1) left + chartWidth / 2f else left + index * scaleX
            val valueY = pair.second.coerceAtLeast(0f)
            val y = bottom - (valueY - axisMin) * scaleY

            pointPositions.add(x to y)

            if (index > 0) {
                val isTargetConnection = (index == targetIndex || index - 1 == targetIndex)
                if (!isTargetConnection) {
                    canvas.drawLine(lastX, lastY, x, y, paintLine)
                }
            }

            val pointPaint = if (index == targetIndex) {
                Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = Color.RED
                    style = Paint.Style.FILL
                }
            } else {
                paintPoint
            }
            canvas.drawCircle(x, y, pointRadius, pointPaint)

            if (index == 0 || index == n - 1 || index % showEvery == 0) {
                val baseLabel = when {
                    pair.first.startsWith("TARGET_DATE::") -> {
                        // Usa la data salvata come label
                        pair.first.removePrefix("TARGET_DATE::")
                    }
                    pair.first.startsWith("TARGET_FIXED::") -> {
                        // Etichetta standard "TARGET"
                        pair.first.removePrefix("TARGET_FIXED::")
                    }
                    chartType == ChartType.MAX -> "${pair.first}\n${pair.second.toInt()} kg"
                    else -> pair.first
                }
                val lines = baseLabel.split("\n")
                val baseY = bottom + 6f.dpToPx(context)
                lines.forEachIndexed { i, line ->
                    canvas.drawText(
                        line,
                        x,
                        baseY + i * paintTextX.textSize,
                        paintTextX
                    )
                }
            }

            lastX = x
            lastY = y
        }

        // tooltip se c'è un punto selezionato
        selectedIndex?.let { idx ->
            if (idx in points.indices && idx in pointPositions.indices) {
                val (px, py) = pointPositions[idx]
                drawTooltip(canvas, px, py, points[idx])
            }
        }
    }

    private fun drawTooltip(canvas: Canvas, px: Float, py: Float, point: Pair<String, Float>) {
        // testo tooltip: label X + valore formattato
        val valueString = formatYLabel(point.second)
        val label = "${point.first}: $valueString"

        val textWidth = paintTooltipText.measureText(label)
        val textHeight = paintTooltipText.textSize

        val boxWidth = textWidth + tooltipPadding * 2
        val boxHeight = textHeight + tooltipPadding * 2

        val boxLeft = (px - boxWidth / 2f).coerceAtLeast(4f.dpToPx(context))
        val boxRight = (boxLeft + boxWidth).coerceAtMost(width - 4f.dpToPx(context))
        val boxTop = (py - pointRadiusDp.dpToPx(context) - boxHeight - 6f.dpToPx(context))
            .coerceAtLeast(4f.dpToPx(context))
        val boxBottom = boxTop + boxHeight

        tooltipRect.set(boxLeft, boxTop, boxRight, boxBottom)
        canvas.drawRoundRect(tooltipRect, tooltipRadius, tooltipRadius, paintTooltipBg)

        val textX = tooltipRect.left + tooltipPadding
        val textY = tooltipRect.top + tooltipPadding + textHeight * 0.85f
        canvas.drawText(label, textX, textY, paintTooltipText)
    }

    // gestione touch: seleziona il punto più vicino
    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (points.isEmpty() || pointPositions.isEmpty()) return super.onTouchEvent(event)

        when (event.action) {
            MotionEvent.ACTION_DOWN,
            MotionEvent.ACTION_MOVE -> {
                val x = event.x
                val y = event.y

                var bestIndex: Int? = null
                var bestDist = Float.MAX_VALUE

                pointPositions.forEachIndexed { index, (px, py) ->
                    val dx = px - x
                    val dy = py - y
                    val dist = sqrt(dx * dx + dy * dy)
                    if (dist < bestDist && dist <= touchRadius) {
                        bestDist = dist
                        bestIndex = index
                    }
                }

                if (bestIndex != selectedIndex) {
                    selectedIndex = bestIndex
                    invalidate()
                }

                return true
            }

            MotionEvent.ACTION_UP,
            MotionEvent.ACTION_CANCEL -> {
                // il tooltip scompare quando togli il dito

                selectedIndex = null
                invalidate()
                performClick()
                return true
            }
        }
        return super.onTouchEvent(event)
    }

    override fun performClick(): Boolean {
        return super.performClick()
    }

    // step intervallo buono per l'asse Y
    private fun niceInterval(range: Float): Float {
        if (!range.isFinite() || range <= 0f) return 1f
        val raw = range / 5f
        val exp = floor(log10(raw.toDouble())).toInt()
        val pow10 = 10f.pow(exp)
        val digit = raw / pow10
        val step = when {
            digit < 1.5f -> 1f
            digit < 3.5f -> 2f
            digit < 7.5f -> 5f
            else -> 10f
        }
        return step * pow10
    }

    private fun formatYLabel(v: Float): String {
        return when (chartType) {
            ChartType.DISTANCE -> String.format("%.1f", v)
            ChartType.DURATION -> String.format("%.0f", v)
            ChartType.CALORIES -> String.format("%.0f", v)
            ChartType.BMI -> String.format("%.1f", v)
            else -> String.format("%.0f", v)
        }
    }
}

// Estensioni dp -> px
fun Int.dpToPx(context: Context): Int =
    (this * context.resources.displayMetrics.density).toInt()

fun Float.dpToPx(context: Context): Float =
    this * context.resources.displayMetrics.density



