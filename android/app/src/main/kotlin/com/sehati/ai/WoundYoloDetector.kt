package com.sehati.ai

import android.content.Context

/**
 * On-device YOLOv8 wound detector backed by ONNX Runtime Android.
 * Expects assets/models/wound_best.onnx with 7 wound classes.
 */
class WoundYoloDetector(context: Context) {

    companion object {
        private const val MODEL_ASSET_PATH = "assets/models/wound_best.onnx"
        private const val DEFAULT_CONF_THRESHOLD = 0.50f

        private val CLASS_NAMES = arrayOf(
            "Luka Bakar",
            "Luka Lecet",
            "Memar",
            "Luka Sayat",
            "Luka Robek",
            "Luka Operasi",
            "Luka Kronis / Ulkus"
        )
    }

    private val engine = OnnxYoloEngine(
        context = context,
        modelAssetPath = MODEL_ASSET_PATH,
        cacheFileName = "wound_best.onnx",
        labelsProvider = { CLASS_NAMES },
        defaultConfThreshold = DEFAULT_CONF_THRESHOLD,
        iouThreshold = 0.45f,
        maxDetections = 5,
        relativeScoreRatio = 0.72f,
        highConfOverride = 0.72f,
        filterEdgeArtifacts = true,
        primaryResultKey = "primary_wound",
        emptySummaryText = "Tidak ada luka luar terdeteksi dengan keyakinan cukup.",
        unitSuffix = "area"
    )

    fun detect(imagePath: String, confThreshold: Float = DEFAULT_CONF_THRESHOLD): Map<String, Any> {
        return engine.detect(imagePath, confThreshold)
    }
}
