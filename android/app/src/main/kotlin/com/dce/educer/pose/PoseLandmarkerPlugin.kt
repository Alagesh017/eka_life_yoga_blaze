package com.dce.educer.pose

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.nio.ByteBuffer
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference

class PoseLandmarkerPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler,
    PluginRegistry.RequestPermissionsResultListener {

    private val engine = PoseEngine()
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()

    private var appContext: Context? = null
    private var activity: Activity? = null
    private var activityBinding: ActivityPluginBinding? = null
    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var sink: EventChannel.EventSink? = null
    private var pendingPermission: MethodChannel.Result? = null

    private val pendingFrameArgs = AtomicReference<Map<String, Any?>?>(null)
    private val frameWorkerActive = AtomicBoolean(false)

    /**
     * The native [PoseEngine] is a singleton shared by every Dart `PoseLandmarkerService`.
     * Screen handoffs (e.g. `pushReplacement` to the next yoga) mount the new screen and
     * call `start()` *before* the old screen's `dispose()` runs `stop()`/`dispose()`.
     * Without ref-counting the old screen would close the landmarker the new screen is
     * using, killing landmarks/accuracy on the next pose.
     */
    private val activeSessions = AtomicInteger(0)

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        methodChannel = MethodChannel(binding.binaryMessenger, "com.dce.educer/pose").also {
            it.setMethodCallHandler(this)
        }
        eventChannel = EventChannel(binding.binaryMessenger, "com.dce.educer/pose/events").also {
            it.setStreamHandler(this)
        }
        engine.onLandmarks = { data ->
            main.post {
                val s = sink ?: return@post
                if (!engine.isRunning) return@post
                s.success(data.toList())
            }
        }
        engine.onPipelineIdle = { scheduleFrameDrain() }
        engine.onError = { msg -> android.util.Log.e("PoseLandmarker", msg) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel?.setMethodCallHandler(null)
        eventChannel?.setStreamHandler(null)
        engine.dispose()
        worker.shutdown()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivity() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        activity = null
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "requestCameraPermission" -> {
                val act = activity
                    ?: return result.error("NO_ACTIVITY", "No activity", null)
                if (ContextCompat.checkSelfPermission(act, Manifest.permission.CAMERA) ==
                    PackageManager.PERMISSION_GRANTED
                ) {
                    result.success(true)
                } else {
                    pendingPermission = result
                    ActivityCompat.requestPermissions(
                        act,
                        arrayOf(Manifest.permission.CAMERA),
                        REQ_CAMERA,
                    )
                }
            }
            "initialize" -> {
                val ctx = appContext ?: return result.error("NO_CONTEXT", null, null)
                val modelPath = call.argument<String>("modelPath")
                val useGpu = call.argument<Boolean>("useGpu") ?: false
                if (modelPath.isNullOrBlank()) {
                    return result.error("INIT_FAILED", "modelPath required", null)
                }
                android.util.Log.i(
                    "PoseLandmarker",
                    "initialize request modelPath=$modelPath useGpu=$useGpu",
                )
                // MediaPipe Graph static init uses Flogger stack inspection; must not run on a
                // background thread in R8 release builds (see proguard-rules.pro).
                main.post {
                    try {
                        engine.initialize(ctx, modelPath, useGpu)
                        android.util.Log.i("PoseLandmarker", "initialize success")
                        result.success(null)
                    } catch (t: Throwable) {
                        android.util.Log.e("PoseLandmarker", "initialize failed", t)
                        result.error(
                            "INIT_FAILED",
                            t.message ?: "Could not load pose model. Rebuild the app.",
                            t.javaClass.simpleName,
                        )
                    }
                }
            }
            "start" -> {
                // Only actually start the engine when the first session comes alive;
                // subsequent sessions just bump the counter so a handoff doesn't stop it.
                if (activeSessions.getAndIncrement() == 0) {
                    engine.start()
                }
                result.success(null)
            }
            "stop" -> {
                if (activeSessions.decrementAndGet() <= 0) {
                    activeSessions.set(0)
                    engine.stop()
                    YuvPipelineConfig.resetSession()
                }
                result.success(null)
            }
            "dispose" -> {
                // `dispose` is also a release (some screens call dispose without an
                // explicit stop). Decrement, and only tear the landmarker down once no
                // session is using it — otherwise the next-yoga handoff would close the
                // landmarker the new screen is using, killing landmarks/accuracy.
                if (activeSessions.decrementAndGet() <= 0) {
                    activeSessions.set(0)
                    engine.stop()
                    engine.dispose()
                }
                result.success(null)
            }
            "processCameraFrame" -> {
                val args = call.arguments as? Map<*, *> ?: run {
                    result.success(null)
                    return
                }
                @Suppress("UNCHECKED_CAST")
                pendingFrameArgs.set(args as Map<String, Any?>)
                scheduleFrameDrain()
                result.success(null)
            }
            "setLowLightInferenceConfig" -> {
                val map = call.arguments as? Map<*, *>
                if (map != null) {
                    LowLightPreprocessor.updateConfig(parseLowLightConfig(map))
                }
                result.success(null)
            }
            "resetLowLightAdaptiveState" -> {
                LowLightPreprocessor.resetAdaptiveState()
                result.success(null)
            }
            "getLowLightFrameStats" -> {
                val s = LowLightPreprocessor.lastStats
                result.success(
                    mapOf(
                        "meanLuma" to s.meanLuma.toDouble(),
                        "preprocessMs" to s.preprocessMs,
                        "appliedMode" to s.appliedMode.name,
                        "adaptiveActive" to s.adaptiveActive,
                    ),
                )
            }
            "setYuvPipelineMode" -> {
                val mode = call.argument<String>("mode")
                YuvPipelineConfig.mode = when (mode) {
                    "DIRECT_INFERENCE" -> YuvPipelineMode.DIRECT_INFERENCE
                    else -> YuvPipelineMode.LEGACY_JPEG
                }
                result.success(null)
            }
            "resetYuvConversionBuffers" -> {
                YuvPipelineConfig.resetSession()
                result.success(null)
            }
            "getYuvPipelineStats" -> {
                result.success(
                    mapOf(
                        "configuredMode" to YuvPipelineConfig.mode.name,
                        "lastUsedMode" to YuvPipelineConfig.lastUsedMode.name,
                        "lastConversionMs" to YuvPipelineConfig.lastConversionMs,
                        "lastFallbackToLegacy" to YuvPipelineConfig.lastFallbackToLegacy,
                    ),
                )
            }
            else -> result.notImplemented()
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQ_CAMERA) return false
        pendingPermission?.success(
            grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED,
        )
        pendingPermission = null
        return true
    }

    private fun scheduleFrameDrain() {
        if (!frameWorkerActive.compareAndSet(false, true)) return
        worker.execute {
            try {
                while (true) {
                    val args = pendingFrameArgs.getAndSet(null) ?: break
                    processFrameOnWorker(args)
                }
            } finally {
                frameWorkerActive.set(false)
                if (pendingFrameArgs.get() != null) scheduleFrameDrain()
            }
        }
    }

    private fun processFrameOnWorker(args: Map<String, Any?>) {
        if (engine.isInferenceInFlight) {
            pendingFrameArgs.set(args)
            return
        }
        val format = args["format"] as? String ?: return
        val width = (args["width"] as? Number)?.toInt() ?: 0
        val height = (args["height"] as? Number)?.toInt() ?: 0
        val rotation = (args["rotation"] as? Number)?.toInt() ?: 0
        val ts = (args["timestampMs"] as? Number)?.toLong()
            ?: SystemClock.uptimeMillis()
        try {
            val bitmap = when (format) {
                "bgra" -> {
                    val bytes = byteArrayFromPlatform(args["bgra"])
                    if (bytes == null) {
                        engine.emitDroppedFrame(ts)
                        return
                    }
                    CameraImageConverter.bgraToBitmap(width, height, bytes, rotation)
                }
                "yuv420" -> {
                    val y = byteArrayFromPlatform(args["y"])
                    val u = byteArrayFromPlatform(args["u"])
                    val v = byteArrayFromPlatform(args["v"])
                    if (y == null || u == null || v == null) {
                        engine.emitDroppedFrame(ts)
                        return
                    }
                    val yuv = InferenceBitmapFactory.fromYuv420(
                        width, height,
                        y, u, v,
                        (args["yRowStride"] as? Number)?.toInt() ?: width,
                        (args["uRowStride"] as? Number)?.toInt() ?: width / 2,
                        (args["vRowStride"] as? Number)?.toInt() ?: width / 2,
                        (args["yPixelStride"] as? Number)?.toInt() ?: 1,
                        (args["uPixelStride"] as? Number)?.toInt() ?: 1,
                        (args["vPixelStride"] as? Number)?.toInt() ?: 1,
                        rotation,
                    )
                    engine.detect(
                        yuv.bitmap,
                        ts,
                        fromYuvConversionPool = yuv.skipExtraScale,
                        skipExtraScale = yuv.skipExtraScale,
                    )
                    return
                }
                else -> return
            }
            engine.detect(bitmap, ts)
        } catch (t: Throwable) {
            android.util.Log.e("PoseLandmarker", "frame failed", t)
            engine.emitDroppedFrame(ts)
        }
    }

    private fun parseLowLightConfig(map: Map<*, *>): LowLightInferenceConfig {
        val modeRaw = map["mode"] as? String ?: "OFF"
        val mode = try {
            LowLightInferenceMode.valueOf(modeRaw)
        } catch (_: IllegalArgumentException) {
            LowLightInferenceMode.OFF
        }
        return LowLightInferenceConfig(
            mode = mode,
            gamma = (map["gamma"] as? Number)?.toFloat() ?: 1.12f,
            brightnessOffset = (map["brightnessOffset"] as? Number)?.toFloat() ?: 0.05f,
            contrast = (map["contrast"] as? Number)?.toFloat() ?: 1.10f,
            darkEnterLuma = (map["darkEnterLuma"] as? Number)?.toFloat() ?: 0.28f,
            darkExitLuma = (map["darkExitLuma"] as? Number)?.toFloat() ?: 0.36f,
            maxGain = (map["maxGain"] as? Number)?.toFloat() ?: 1.30f,
            tileGrid = (map["tileGrid"] as? Number)?.toInt() ?: 4,
        )
    }

    companion object {
        private const val REQ_CAMERA = 7421

        private fun byteArrayFromPlatform(value: Any?): ByteArray? = when (value) {
            is ByteArray -> value
            is ByteBuffer -> {
                val dup = value.duplicate()
                val out = ByteArray(dup.remaining())
                dup.get(out)
                out
            }
            else -> null
        }
    }
}