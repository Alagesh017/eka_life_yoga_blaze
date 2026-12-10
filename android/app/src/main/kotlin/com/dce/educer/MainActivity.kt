package com.dce.educer

import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Bundle
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.google.android.gms.auth.api.signin.GoogleSignIn
import com.google.android.gms.auth.api.signin.GoogleSignInAccount
import com.google.android.gms.auth.api.signin.GoogleSignInClient
import com.google.android.gms.auth.api.signin.GoogleSignInOptions
import com.google.android.gms.common.api.ApiException
import com.google.android.gms.tasks.Task
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.GoogleAuthProvider
import com.dce.educer.pose.PoseLandmarkerPlugin

class MainActivity: FlutterFragmentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        AppContextHolder.appContext = applicationContext
        WindowCompat.setDecorFitsSystemWindows(window, true)
        createNotificationChannels()
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val notificationManager = getSystemService(NotificationManager::class.java)
            val stepChannel = NotificationChannel(
                "step_counter_channel",
                "Step tracking",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Tracks your steps in the background"
                setShowBadge(false)
            }
            notificationManager.createNotificationChannel(stepChannel)
        }
    }

    private val CHANNEL = "com.dce.educer/social_auth"
    private val BLAZE_POSE_CHANNEL = "com.dce.educer/blaze_pose"
    private val STEP_CHANNEL = "com.dce.educer/step_sensor"
    private val HEALTH_CHANNEL = "com.dce.educer/health_permissions"
    private val RC_SIGN_IN = 9001
    private lateinit var googleSignInClient: GoogleSignInClient
    private lateinit var firebaseAuth: FirebaseAuth
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(PoseLandmarkerPlugin())

        firebaseAuth = FirebaseAuth.getInstance()

        val gso = GoogleSignInOptions.Builder(GoogleSignInOptions.DEFAULT_SIGN_IN)
            .requestEmail()
            .requestId()
            .requestProfile()
            .requestIdToken("378888909006-c1aa72botu7q90jeb9ara7v297i3g1ms.apps.googleusercontent.com")
            .build()

        googleSignInClient = GoogleSignIn.getClient(this, gso)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "signInWithGoogle" -> {
                    pendingResult = result
                    signInWithGoogle()
                }
                "signOut" -> {
                    signOut(result)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, STEP_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isStepCounterAvailable" -> {
                    val sm = getSystemService(Context.SENSOR_SERVICE) as SensorManager
                    val available = sm.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null
                    result.success(available)
                }
                "readStepCounter" -> {
                    readStepCounterOnce(result)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, HEALTH_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasHealthStepsPermission" -> {
                    result.success(hasHealthStepsPermission())
                }
                "openHealthConnectPermissionSettings" -> {
                    result.success(openHealthConnectPermissionSettings())
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BLAZE_POSE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "initialize" -> {
                        val modelPath = call.argument<String>("modelPath")
                        val useGpu = call.argument<Boolean>("useGpu") ?: false
                        val ok = modelPath != null &&
                            BlazePoseLandmarkerHolder.initialize(modelPath, useGpu)
                        result.success(ok)
                    }
                    "processFrame" -> {
                        @Suppress("UNCHECKED_CAST")
                        val planes = call.argument<List<Map<String, Any>>>("planes").orEmpty()
                        val width = call.argument<Int>("width") ?: 0
                        val height = call.argument<Int>("height") ?: 0
                        val format = call.argument<String>("format") ?: "nv21"
                        val rotation = call.argument<Int>("rotation") ?: 0
                        result.success(
                            BlazePoseLandmarkerHolder.processFrame(
                                planes,
                                width,
                                height,
                                format,
                                rotation,
                            ),
                        )
                    }
                    "dispose" -> {
                        BlazePoseLandmarkerHolder.dispose()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasHealthStepsPermission(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            return ContextCompat.checkSelfPermission(
                this,
                "android.permission.health.READ_STEPS"
            ) == PackageManager.PERMISSION_GRANTED
        }
        return false
    }

    private fun openHealthConnectPermissionSettings(): Boolean {
        return try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                Intent("android.health.connect.action.MANAGE_HEALTH_PERMISSIONS").apply {
                    putExtra(Intent.EXTRA_PACKAGE_NAME, packageName)
                }
            } else {
                Intent("androidx.health.ACTION_HEALTH_CONNECT_SETTINGS")
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            try {
                val launch = packageManager.getLaunchIntentForPackage(
                    "com.google.android.apps.healthdata"
                )
                if (launch != null) {
                    startActivity(launch)
                    true
                } else {
                    false
                }
            } catch (_: Exception) {
                false
            }
        }
    }

    private fun readStepCounterOnce(result: MethodChannel.Result) {
        val sm = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val sensor = sm.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (sensor == null) {
            result.success(null)
            return
        }

        val handler = Handler(Looper.getMainLooper())
        var delivered = false

        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                if (delivered) return
                delivered = true
                sm.unregisterListener(this)
                handler.removeCallbacksAndMessages(null)
                result.success(event.values[0].toInt())
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        handler.postDelayed({
            if (!delivered) {
                delivered = true
                sm.unregisterListener(listener)
                result.success(null)
            }
        }, 1200)

        val registered = sm.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_FASTEST)
        if (!registered) {
            handler.removeCallbacksAndMessages(null)
            result.success(null)
        }
    }

    private fun signInWithGoogle() {
        if (pendingResult == null) {
            android.util.Log.w("GoogleSignIn", "No pending Flutter result to resolve.")
            return
        }
        val signInIntent = googleSignInClient.signInIntent
        startActivityForResult(signInIntent, RC_SIGN_IN)
    }

    private fun signOut(result: MethodChannel.Result) {
        firebaseAuth.signOut()
        googleSignInClient.signOut().addOnCompleteListener(this) {
            googleSignInClient.revokeAccess().addOnCompleteListener(this) {
                result.success(null)
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == RC_SIGN_IN) {
            if (resultCode != Activity.RESULT_OK) {
                pendingResult?.error("SIGN_IN_CANCELLED", "Google Sign In was canceled by the user.", null)
                pendingResult = null
                return
            }
            val task = GoogleSignIn.getSignedInAccountFromIntent(data)
            handleSignInResult(task)
        }
    }

    private fun handleSignInResult(completedTask: Task<GoogleSignInAccount>) {
        try {
            val account = completedTask.getResult(ApiException::class.java)
            val credential = GoogleAuthProvider.getCredential(account.idToken, null)
            firebaseAuth.signInWithCredential(credential)
                .addOnCompleteListener(this) { task ->
                    if (task.isSuccessful) {
                        val firebaseUser = firebaseAuth.currentUser
                        firebaseUser?.getIdToken(true)?.addOnCompleteListener { tokenTask ->
                            if (tokenTask.isSuccessful) {
                                val firebaseIdToken = tokenTask.result?.token
                                val userData = hashMapOf(
                                    "email" to account.email,
                                    "displayName" to account.displayName,
                                    "photoUrl" to account.photoUrl?.toString(),
                                    "id" to firebaseUser?.uid,
                                    "idToken" to firebaseIdToken
                                )
                                pendingResult?.success(userData)
                                pendingResult = null
                            } else {
                                pendingResult?.error("FIREBASE_TOKEN_FAILED", "Failed to get Firebase ID token", null)
                                pendingResult = null
                            }
                        }
                    } else {
                        pendingResult?.error("FIREBASE_AUTH_FAILED", "Firebase authentication failed: ${task.exception?.message}", null)
                        pendingResult = null
                    }
                }
        } catch (e: ApiException) {
            pendingResult?.error("SIGN_IN_FAILED", "Google Sign In failed: ${e.statusCode} - ${e.message}", null)
            pendingResult = null
        }
    }
}