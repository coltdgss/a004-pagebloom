// © 2026 G-SS CO.,LTD
package com.gsslabs.pagebloom

import android.app.Activity
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.speech.ModelDownloadListener
import android.speech.RecognitionListener
import android.speech.RecognitionSupport
import android.speech.RecognitionSupportCallback
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.view.HapticFeedbackConstants
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/**
 * A004-CR-044 Speak to write. Only the on-device recognizer is used
 * (SpeechRecognizer.createOnDeviceSpeechRecognizer, Android 12+), so the
 * diary's audio never leaves the phone (RULE-07). Where the phone has no
 * on-device recognizer, available() is false and the app hides Speak.
 *
 * Methods: available(locale) -> Boolean, start(locale), stop(), cancel(),
 * pack(locale) -> {"state": "ready"|"missing"|"downloading"|"unsupported"|"unknown", "name"},
 * download(locale) -> Boolean (A004-CR-045: the phone's own language pack,
 * downloaded by the system speech service; the app sends nothing itself).
 * Events: {"t":"partial"|"final"|"level"|"error"|"end"|"pack", "text", "level", "code",
 * "state": "progress"|"scheduled"|"done"|"failed", "progress"}.
 * Nothing here logs what was said.
 */
class Dictation(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private var sink: EventChannel.EventSink? = null
    private var recognizer: SpeechRecognizer? = null
    private var locale: String? = null
    private var stopping = false
    private var restarted = false
    private var helper: SpeechRecognizer? = null

    /** Up to 10 minutes of phrases in one Speak session. */
    private var phrases = 0

    init {
        MethodChannel(messenger, "com.gsslabs.pagebloom/dictation").setMethodCallHandler(this)
        EventChannel(messenger, "com.gsslabs.pagebloom/dictation/events").setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    override fun onMethodCall(call: io.flutter.plugin.common.MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "available" -> result.success(onDeviceAvailable())
            "start" -> {
                if (!onDeviceAvailable()) {
                    result.success(false)
                    return
                }
                locale = call.argument<String>("locale")
                stopping = false
                restarted = false
                phrases = 0
                begin()
                result.success(true)
            }
            "stop" -> {
                // Stop listening; the recognizer still sends the last words.
                stopping = true
                recognizer?.stopListening()
                result.success(null)
            }
            "cancel" -> {
                stopping = true
                release()
                helper?.destroy()
                helper = null
                result.success(null)
            }
            "pack" -> pack(call.argument<String>("locale"), result)
            "download" -> result.success(download(call.argument<String>("locale")))
            else -> result.notImplemented()
        }
    }

    private fun onDeviceAvailable(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            SpeechRecognizer.isOnDeviceRecognitionAvailable(activity)

    private fun languageName(tag: String?): String =
        tag?.let { Locale.forLanguageTag(it).getDisplayLanguage(Locale.ENGLISH) }.orEmpty()

    private fun packIntent(tag: String?): Intent =
        Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            tag?.let { putExtra(RecognizerIntent.EXTRA_LANGUAGE, it) }
        }

    /** CR-045: is the language pack for [tag] on the phone? Android 13+ can tell. */
    private fun pack(tag: String?, result: MethodChannel.Result) {
        val name = languageName(tag)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || !onDeviceAvailable() || tag == null) {
            result.success(mapOf("state" to "unknown", "name" to name))
            return
        }
        val r = SpeechRecognizer.createOnDeviceSpeechRecognizer(activity)
        var answered = false
        fun answer(state: String) {
            if (answered) return
            answered = true
            activity.runOnUiThread {
                r.destroy()
                result.success(mapOf("state" to state, "name" to name))
            }
        }
        val lang = Locale.forLanguageTag(tag).language
        fun has(list: List<String>) = list.any {
            it.equals(tag, ignoreCase = true) || Locale.forLanguageTag(it).language == lang
        }
        r.checkRecognitionSupport(
            packIntent(tag),
            activity.mainExecutor,
            object : RecognitionSupportCallback {
                override fun onSupportResult(support: RecognitionSupport) {
                    answer(
                        when {
                            has(support.installedOnDeviceLanguages) -> "ready"
                            has(support.pendingOnDeviceLanguages) -> "downloading"
                            has(support.supportedOnDeviceLanguages) -> "missing"
                            else -> "unsupported"
                        },
                    )
                }
                override fun onError(error: Int) = answer("unknown")
            },
        )
    }

    /**
     * CR-045: ask the system speech service to download the pack. Android 14+
     * reports progress; Android 13 starts it and the app checks again later.
     */
    private fun download(tag: String?): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || !onDeviceAvailable() || tag == null) {
            return false
        }
        val r = SpeechRecognizer.createOnDeviceSpeechRecognizer(activity)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            r.triggerModelDownload(
                packIntent(tag),
                activity.mainExecutor,
                object : ModelDownloadListener {
                    override fun onProgress(completedPercent: Int) =
                        send(mapOf("t" to "pack", "state" to "progress", "progress" to completedPercent))
                    override fun onSuccess() {
                        send(mapOf("t" to "pack", "state" to "done"))
                        r.destroy()
                    }
                    override fun onScheduled() {
                        // The system waits (for example for Wi-Fi) and finishes later.
                        send(mapOf("t" to "pack", "state" to "scheduled"))
                        r.destroy()
                    }
                    override fun onError(error: Int) {
                        send(mapOf("t" to "pack", "state" to "failed", "code" to error))
                        r.destroy()
                    }
                },
            )
        } else {
            r.triggerModelDownload(packIntent(tag))
            send(mapOf("t" to "pack", "state" to "scheduled"))
            // Kept until the next download or the app closes the bar.
            helper?.destroy()
            helper = r
        }
        return true
    }

    private fun begin() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        release()
        val r = SpeechRecognizer.createOnDeviceSpeechRecognizer(activity)
        recognizer = r
        r.setRecognitionListener(listener)
        activity.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        r.startListening(intent())
    }

    private fun intent(): Intent =
        Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            locale?.let { putExtra(RecognizerIntent.EXTRA_LANGUAGE, it) }
            // Long diary thoughts: wait a little longer before ending a phrase.
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 2500L)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 2000L)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                // Spoken punctuation and auto punctuation where supported.
                putExtra(RecognizerIntent.EXTRA_ENABLE_FORMATTING, RecognizerIntent.FORMATTING_OPTIMIZE_QUALITY)
            }
        }

    private fun again() {
        phrases++
        if (phrases > 200) {
            finish()
            return
        }
        restarted = true
        recognizer?.let { r ->
            // Reuse the same recognizer: no new model load between phrases.
            r.cancel()
            r.startListening(intent())
        } ?: begin()
    }

    private fun release() {
        recognizer?.destroy()
        recognizer = null
        activity.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private fun send(map: Map<String, Any?>) {
        activity.runOnUiThread { sink?.success(map) }
    }

    private fun texts(b: Bundle?): String =
        b?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull() ?: ""

    private val listener = object : RecognitionListener {
        override fun onReadyForSpeech(params: Bundle?) {
            if (!restarted) {
                activity.window.decorView.performHapticFeedback(
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) HapticFeedbackConstants.CONFIRM
                    else HapticFeedbackConstants.VIRTUAL_KEY,
                )
            }
            send(mapOf("t" to "ready"))
        }
        override fun onBeginningOfSpeech() {}
        override fun onRmsChanged(rmsdB: Float) {
            // About -2..10 dB → 0..1 for the level ring.
            send(mapOf("t" to "level", "level" to ((rmsdB + 2f) / 12f).coerceIn(0f, 1f).toDouble()))
        }
        override fun onBufferReceived(buffer: ByteArray?) {}
        override fun onEndOfSpeech() {}
        override fun onError(error: Int) {
            // A pause with no words ends one phrase: keep listening until Stop.
            val quiet = error == SpeechRecognizer.ERROR_NO_MATCH ||
                error == SpeechRecognizer.ERROR_SPEECH_TIMEOUT
            if (quiet && !stopping) {
                again()
                return
            }
            if (!quiet) send(mapOf("t" to "error", "code" to error))
            finish()
        }
        override fun onResults(results: Bundle?) {
            val t = texts(results)
            if (t.isNotBlank()) send(mapOf("t" to "final", "text" to t))
            // One phrase done: listen for the next until the person taps Stop.
            if (stopping) finish() else again()
        }
        override fun onPartialResults(partialResults: Bundle?) {
            val t = texts(partialResults)
            if (t.isNotBlank()) send(mapOf("t" to "partial", "text" to t))
        }
        override fun onEvent(eventType: Int, params: Bundle?) {}
    }

    private fun finish() {
        activity.window.decorView.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
        release()
        send(mapOf("t" to "end"))
    }
}
