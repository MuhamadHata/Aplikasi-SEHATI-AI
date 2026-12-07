package com.sehati.ai

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.media.ExifInterface
import io.flutter.FlutterInjector
import java.io.File
import java.io.FileOutputStream
import java.nio.FloatBuffer
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Shared on-device YOLOv8 / YOLO11 ONNX Runtime detector engine for SEHATI-AI.
 * Expects FP32 ONNX input [1, 3, 640, 640] and anchorless output [1, 4 + numClasses, 8400].
 */
class OnnxYoloEngine(
    private val context: Context,
    private val modelAssetPath: String,
    private val cacheFileName: String,
    private val labelsProvider: () -> Array<String>,
    private val defaultConfThreshold: Float = 0.50f,
    private val iouThreshold: Float = 0.45f,
    private val maxDetections: Int = 5,
    private val relativeScoreRatio: Float = 0.72f,
    private val highConfOverride: Float = 0.72f,
    private val filterEdgeArtifacts: Boolean = true,
    private val primaryResultKey: String = "primary_label",
    private val emptySummaryText: String = "Tidak ada objek terdeteksi dengan keyakinan cukup.",
    private val unitSuffix: String = "area"
) {

    companion object {
        private const val INPUT_SIZE = 640
        private const val NUM_ANCHORS = 8400
    }

    private val env: OrtEnvironment by lazy { OrtEnvironment.getEnvironment() }
    @Volatile
    private var session: OrtSession? = null
    @Volatile
    private var inputName: String = "images"
    @Volatile
    private var cachedLabels: Array<String>? = null
    private val sessionLock = Any()

    data class CandidateBox(
        val classIdx: Int,
        val label: String,
        val confidence: Float,
        val x1: Float,
        val y1: Float,
        val x2: Float,
        val y2: Float
    )

    private fun getLabels(): Array<String> {
        cachedLabels?.let { return it }
        synchronized(sessionLock) {
            cachedLabels?.let { return it }
            val loaded = labelsProvider()
            cachedLabels = loaded
            return loaded
        }
    }

    private fun ensureSession(): OrtSession {
        session?.let { return it }
        synchronized(sessionLock) {
            session?.let { return it }
            val modelFile = ensureModelFileInCache()
            val opts = OrtSession.SessionOptions().apply {
                setIntraOpNumThreads(4)
                setOptimizationLevel(OrtSession.SessionOptions.OptLevel.ALL_OPT)
            }
            val created = env.createSession(modelFile.absolutePath, opts)
            inputName = created.inputNames.firstOrNull() ?: "images"
            session = created
            return created
        }
    }

    private fun ensureModelFileInCache(): File {
        val cacheFile = File(context.cacheDir, cacheFileName)
        val assetKey = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(modelAssetPath)
        val expectedSize = try {
            context.assets.openFd(assetKey).use { it.length }
        } catch (_: Exception) {
            -1L
        }

        if (cacheFile.exists() && cacheFile.length() > 0L &&
            (expectedSize <= 0L || cacheFile.length() == expectedSize)
        ) {
            return cacheFile
        }

        context.assets.open(assetKey).use { input ->
            FileOutputStream(cacheFile).use { output ->
                input.copyTo(output, bufferSize = 64 * 1024)
            }
        }
        return cacheFile
    }

    fun detect(imagePath: String, confThreshold: Float = defaultConfThreshold): Map<String, Any> {
        val labels = getLabels()
        if (labels.isEmpty()) {
            throw IllegalStateException("Daftar label kosong untuk $modelAssetPath")
        }

        val ortSession = ensureSession()
        val bitmap = decodeOrientedBitmap(imagePath)
            ?: throw IllegalArgumentException("Gagal membuka file gambar: $imagePath")

        try {
            val origW = bitmap.width.toFloat()
            val origH = bitmap.height.toFloat()

            val scale = min(INPUT_SIZE / origW, INPUT_SIZE / origH)
            val newW = (origW * scale).roundToInt().coerceAtLeast(1)
            val newH = (origH * scale).roundToInt().coerceAtLeast(1)
            val padX = ((INPUT_SIZE - newW) / 2.0f)
            val padY = ((INPUT_SIZE - newH) / 2.0f)

            val letterbox = Bitmap.createBitmap(INPUT_SIZE, INPUT_SIZE, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(letterbox)
            canvas.drawColor(Color.rgb(114, 114, 114))
            val paint = Paint(Paint.FILTER_BITMAP_FLAG)
            val dstRect = android.graphics.Rect(
                padX.roundToInt(),
                padY.roundToInt(),
                padX.roundToInt() + newW,
                padY.roundToInt() + newH
            )
            canvas.drawBitmap(bitmap, null, dstRect, paint)

            val pixels = IntArray(INPUT_SIZE * INPUT_SIZE)
            letterbox.getPixels(pixels, 0, INPUT_SIZE, 0, 0, INPUT_SIZE, INPUT_SIZE)
            letterbox.recycle()

            val planeSize = INPUT_SIZE * INPUT_SIZE
            val inputBuffer = FloatBuffer.allocate(3 * planeSize)
            val arr = inputBuffer.array()
            for (i in 0 until planeSize) {
                val p = pixels[i]
                arr[i] = ((p shr 16) and 0xFF) / 255.0f
                arr[planeSize + i] = ((p shr 8) and 0xFF) / 255.0f
                arr[2 * planeSize + i] = (p and 0xFF) / 255.0f
            }
            inputBuffer.rewind()

            val shape = longArrayOf(1L, 3L, INPUT_SIZE.toLong(), INPUT_SIZE.toLong())
            OnnxTensor.createTensor(env, inputBuffer, shape).use { inputTensor ->
                ortSession.run(mapOf(inputName to inputTensor)).use { results ->
                    val outTensor = results[0] as OnnxTensor
                    val outBuf = outTensor.floatBuffer
                    val numClasses = labels.size
                    val required = (4 + numClasses) * NUM_ANCHORS
                    if (outBuf.capacity() < required) {
                        throw IllegalStateException(
                            "Tensor output (${outBuf.capacity()}) tidak sesuai jumlah kelas ($numClasses)"
                        )
                    }

                    var overallTopConf = 0.0f
                    val candidates = ArrayList<CandidateBox>()

                    val actualPadX = padX.roundToInt().toFloat()
                    val actualPadY = padY.roundToInt().toFloat()

                    for (i in 0 until NUM_ANCHORS) {
                        var bestCls = -1
                        var bestScore = 0.0f
                        for (c in 0 until numClasses) {
                            val score = outBuf.get((4 + c) * NUM_ANCHORS + i)
                            if (score > bestScore) {
                                bestScore = score
                                bestCls = c
                            }
                        }

                        if (bestScore > overallTopConf) {
                            overallTopConf = bestScore
                        }

                        if (bestCls >= 0 && bestScore >= confThreshold) {
                            val cx = outBuf.get(i)
                            val cy = outBuf.get(NUM_ANCHORS + i)
                            val bw = outBuf.get(2 * NUM_ANCHORS + i)
                            val bh = outBuf.get(3 * NUM_ANCHORS + i)

                            val x1 = ((cx - bw / 2.0f - actualPadX) / scale / origW).coerceIn(0.0f, 1.0f)
                            val y1 = ((cy - bh / 2.0f - actualPadY) / scale / origH).coerceIn(0.0f, 1.0f)
                            val x2 = ((cx + bw / 2.0f - actualPadX) / scale / origW).coerceIn(0.0f, 1.0f)
                            val y2 = ((cy + bh / 2.0f - actualPadY) / scale / origH).coerceIn(0.0f, 1.0f)

                            val bwNorm = x2 - x1
                            val bhNorm = y2 - y1
                            var isEdgeArtifact = false
                            if (filterEdgeArtifacts) {
                                val touchesVerticalEdge = (x1 <= 0.02f || x2 >= 0.98f) && bwNorm < 0.18f && bhNorm > 0.55f
                                val touchesHorizontalEdge = (y1 <= 0.02f || y2 >= 0.98f) && bhNorm < 0.18f && bwNorm > 0.55f
                                isEdgeArtifact = (touchesVerticalEdge || touchesHorizontalEdge) && bestScore < 0.70f
                            }

                            if (bwNorm > 0.01f && bhNorm > 0.01f && !isEdgeArtifact) {
                                candidates.add(
                                    CandidateBox(
                                        classIdx = bestCls,
                                        label = labels[bestCls],
                                        confidence = bestScore,
                                        x1 = x1,
                                        y1 = y1,
                                        x2 = x2,
                                        y2 = y2
                                    )
                                )
                            }
                        }
                    }

                    val nmsKept = applyClassAgnosticNms(candidates, iouThreshold, maxDetections)
                    val topScore = nmsKept.firstOrNull()?.confidence ?: 0.0f
                    val kept = nmsKept.filter {
                        it.confidence >= max(confThreshold, topScore * relativeScoreRatio) ||
                            it.confidence >= highConfOverride
                    }
                    if (kept.isEmpty()) {
                        return mapOf(
                            "success" to false,
                            "detected_raw" to emptyMap<String, Int>(),
                            "detections" to emptyList<Map<String, Any>>(),
                            primaryResultKey to "",
                            "detected_summary" to emptySummaryText,
                            "top_confidence" to ((overallTopConf * 1000).roundToInt() / 1000.0),
                            "reason" to "confidence_too_low"
                        )
                    }

                    val counts = LinkedHashMap<String, Int>()
                    val detMaps = ArrayList<Map<String, Any>>(kept.size)
                    for (box in kept) {
                        counts[box.label] = (counts[box.label] ?: 0) + 1
                        detMaps.add(
                            mapOf(
                                "label" to box.label,
                                "confidence" to ((box.confidence * 1000).roundToInt() / 1000.0),
                                "bbox" to listOf(
                                    ((box.x1 * 10000).roundToInt() / 10000.0),
                                    ((box.y1 * 10000).roundToInt() / 10000.0),
                                    ((box.x2 * 10000).roundToInt() / 10000.0),
                                    ((box.y2 * 10000).roundToInt() / 10000.0)
                                )
                            )
                        )
                    }

                    val summary = counts.entries.joinToString(", ") { "${it.key} (${it.value} $unitSuffix)" }
                    val topConf = kept.first().confidence
                    return mapOf(
                        "success" to true,
                        "detected_raw" to counts,
                        "detections" to detMaps,
                        primaryResultKey to kept.first().label,
                        "detected_summary" to summary,
                        "top_confidence" to ((topConf * 1000).roundToInt() / 1000.0)
                    )
                }
            }
        } finally {
            bitmap.recycle()
        }
    }

    private fun applyClassAgnosticNms(
        boxes: List<CandidateBox>,
        iouThresh: Float,
        maxBoxes: Int
    ): List<CandidateBox> {
        val sorted = boxes.sortedByDescending { it.confidence }
        val selected = ArrayList<CandidateBox>()

        for (cand in sorted) {
            var suppressed = false
            for (kept in selected) {
                if (computeIoU(kept, cand) > iouThresh) {
                    suppressed = true
                    break
                }
            }
            if (!suppressed) {
                selected.add(cand)
                if (selected.size >= maxBoxes) break
            }
        }
        return selected
    }

    private fun computeIoU(a: CandidateBox, b: CandidateBox): Float {
        val ix1 = max(a.x1, b.x1)
        val iy1 = max(a.y1, b.y1)
        val ix2 = min(a.x2, b.x2)
        val iy2 = min(a.y2, b.y2)
        val inter = max(0.0f, ix2 - ix1) * max(0.0f, iy2 - iy1)
        if (inter <= 0.0f) return 0.0f
        val areaA = (a.x2 - a.x1) * (a.y2 - a.y1)
        val areaB = (b.x2 - b.x1) * (b.y2 - b.y1)
        val union = areaA + areaB - inter
        return if (union > 0.0f) inter / union else 0.0f
    }

    private fun decodeOrientedBitmap(path: String): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null

        var sampleSize = 1
        val maxSide = max(bounds.outWidth, bounds.outHeight)
        while (maxSide / sampleSize > 1280) {
            sampleSize *= 2
        }

        val decodeOpts = BitmapFactory.Options().apply {
            inSampleSize = sampleSize
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        val raw = BitmapFactory.decodeFile(path, decodeOpts) ?: return null

        val orientation = try {
            ExifInterface(path).getAttributeInt(
                ExifInterface.TAG_ORIENTATION,
                ExifInterface.ORIENTATION_NORMAL
            )
        } catch (_: Exception) {
            ExifInterface.ORIENTATION_NORMAL
        }

        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.postScale(-1f, 1f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.postScale(1f, -1f)
            else -> return raw
        }

        val rotated = Bitmap.createBitmap(raw, 0, 0, raw.width, raw.height, matrix, true)
        if (rotated !== raw) {
            raw.recycle()
        }
        return rotated
    }
}

