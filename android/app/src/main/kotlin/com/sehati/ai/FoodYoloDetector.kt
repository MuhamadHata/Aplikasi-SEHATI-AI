package com.sehati.ai

import android.content.Context
import io.flutter.FlutterInjector
import org.json.JSONArray

/**
 * On-device YOLO11s food & beverage detector backed by ONNX Runtime Android.
 * Expects assets/models/food_best.onnx and assets/models/food_labels.json.
 */
class FoodYoloDetector(private val context: Context) {

    companion object {
        private const val MODEL_ASSET_PATH = "assets/models/food_best.onnx"
        private const val LABELS_ASSET_PATH = "assets/models/food_labels.json"
        private const val DEFAULT_CONF_THRESHOLD = 0.38f
    }

    private val engine = OnnxYoloEngine(
        context = context,
        modelAssetPath = MODEL_ASSET_PATH,
        cacheFileName = "food_best.onnx",
        labelsProvider = { loadLabelsFromAssets() },
        defaultConfThreshold = DEFAULT_CONF_THRESHOLD,
        iouThreshold = 0.45f,
        maxDetections = 12,
        relativeScoreRatio = 0.35f,
        highConfOverride = 0.62f,
        filterEdgeArtifacts = false,
        primaryResultKey = "primary_food",
        emptySummaryText = "Belum ada makanan atau minuman yang terdeteksi dengan keyakinan cukup.",
        unitSuffix = "porsi"
    )

    private fun loadLabelsFromAssets(): Array<String> {
        val assetKey = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(LABELS_ASSET_PATH)
        val raw = context.assets.open(assetKey).bufferedReader().use { it.readText() }
        val jsonArr = JSONArray(raw)
        return Array(jsonArr.length()) { idx -> jsonArr.getString(idx) }
    }

    fun detect(imagePath: String, confThreshold: Float = DEFAULT_CONF_THRESHOLD): Map<String, Any> {
        return try {
            val assetKey = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(MODEL_ASSET_PATH)
            context.assets.open(assetKey).close()
            engine.detect(imagePath, confThreshold)
        } catch (_: Exception) {
            mapOf(
                "success" to false,
                "offloaded_to_cloud" to true,
                "message" to "On-device food model tidak dibundle; inferensi dialihkan ke Roboflow Cloud."
            )
        }
    }
}

