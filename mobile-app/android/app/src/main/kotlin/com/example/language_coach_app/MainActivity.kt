package com.example.language_coach_app

import com.google.firebase.Firebase
import com.google.firebase.ai.InferenceMode
import com.google.firebase.ai.InferenceSource
import com.google.firebase.ai.OnDeviceConfig
import com.google.firebase.ai.OnDeviceModelOption
import com.google.firebase.ai.ai
import com.google.firebase.ai.type.GenerativeBackend
import com.google.firebase.ai.type.PublicPreviewAPI
import com.google.firebase.ai.type.generationConfig
import com.google.firebase.ai.type.thinkingConfig
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

@OptIn(PublicPreviewAPI::class)
class MainActivity : FlutterActivity() {
    companion object {
        private const val HYBRID_AI_CHANNEL = "com.innoxpert.speakflow/hybrid_ai"
    }

    private fun resolveModelOption(optionArg: String?): OnDeviceModelOption {
        return when (optionArg?.uppercase()) {
            "STABLE" -> OnDeviceModelOption.STABLE
            "PREVIEW_FAST" -> OnDeviceModelOption.PREVIEW_FAST
            else -> OnDeviceModelOption.PREVIEW
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, HYBRID_AI_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "generateHybridContent" -> {
                        val prompt = call.argument<String>("prompt")
                        if (prompt.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "Prompt must not be empty", null)
                            return@setMethodCallHandler
                        }
                        val modelName = call.argument<String>("modelName") ?: "gemini-3.5-flash"
                        val modeArg = call.argument<String>("mode") ?: "PREFER_ON_DEVICE"
                        val optionArg = call.argument<String>("modelOption") ?: "PREVIEW"
                        val expectJson = call.argument<Boolean>("expectJson") ?: true

                        val inferenceMode = when (modeArg) {
                            "ONLY_ON_DEVICE" -> InferenceMode.ONLY_ON_DEVICE
                            "ONLY_IN_CLOUD" -> InferenceMode.ONLY_IN_CLOUD
                            "PREFER_IN_CLOUD" -> InferenceMode.PREFER_IN_CLOUD
                            else -> InferenceMode.PREFER_ON_DEVICE
                        }
                        val onDeviceOption = resolveModelOption(optionArg)

                        CoroutineScope(Dispatchers.Main).launch {
                            try {
                                val payload = withContext(Dispatchers.IO) {
                                    val model = Firebase.ai(backend = GenerativeBackend.googleAI())
                                        .generativeModel(
                                            modelName = modelName,
                                            generationConfig = generationConfig {
                                                temperature = 0.7f
                                                maxOutputTokens = 700
                                                thinkingConfig = thinkingConfig {
                                                    thinkingBudget = 0
                                                }
                                                if (expectJson) {
                                                    responseMimeType = "application/json"
                                                }
                                            },
                                            onDeviceConfig = OnDeviceConfig(
                                                mode = inferenceMode,
                                                modelOption = onDeviceOption
                                            )
                                        )
                                    val response = model.generateContent(prompt)
                                    val sourceLabel = if (response.inferenceSource == InferenceSource.ON_DEVICE) {
                                        "ON_DEVICE"
                                    } else {
                                        "IN_CLOUD"
                                    }
                                    mapOf(
                                        "text" to (response.text ?: ""),
                                        "inferenceSource" to sourceLabel,
                                        "modelName" to modelName,
                                        "modelOption" to optionArg.uppercase()
                                    )
                                }
                                result.success(payload)
                            } catch (e: Exception) {
                                result.error("HYBRID_AI_ERROR", e.localizedMessage ?: e.toString(), null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
