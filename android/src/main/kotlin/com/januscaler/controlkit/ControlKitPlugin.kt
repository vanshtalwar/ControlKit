package com.januscaler.controlkit

import android.content.Context
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

class ControlKitPlugin : FlutterPlugin, MethodCallHandler {

    companion object {
        private const val TAG = "ControlKitPlugin"
        private const val CHANNEL_METHOD = "com.januscaler.controlkit"
        private const val CHANNEL_EVENTS = "com.januscaler.controlkit/events"
    }

    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private lateinit var appContext: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext

        methodChannel = MethodChannel(binding.binaryMessenger, CHANNEL_METHOD)
        methodChannel.setMethodCallHandler(this)

        eventChannel = EventChannel(binding.binaryMessenger, CHANNEL_EVENTS)
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                Log.d(TAG, "EventChannel: listening")
                ControlKitAccessibilityService.methodChannel = methodChannel
                if (ControlKitAccessibilityService.isRunning()) {
                    events.success(mapOf("event" to "onServiceConnected"))
                }
            }

            override fun onCancel(arguments: Any?) {
                Log.d(TAG, "EventChannel: cancelled")
                ControlKitAccessibilityService.methodChannel = null
            }
        })

        Log.d(TAG, "ControlKitPlugin attached")
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel.setMethodCallHandler(null)
        ControlKitAccessibilityService.methodChannel = null
        Log.d(TAG, "ControlKitPlugin detached")
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        Log.d(TAG, "Method called: ${call.method}")

        when (call.method) {
            "isServiceRunning" -> {
                result.success(ControlKitAccessibilityService.isRunning())
            }

            "isPermissionGranted" -> {
                result.success(ControlKitAccessibilityService.isAccessibilityPermissionGranted(appContext))
            }

            "openAccessibilitySettings" -> {
                try {
                    val intent = ControlKitAccessibilityService.getAccessibilitySettingsIntent()
                    appContext.startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    Log.e(TAG, "Failed to open accessibility settings", e)
                    result.error("OPEN_SETTINGS_FAILED", e.message, null)
                }
            }

            "getScreenSize" -> executeAction("getScreenSize", emptyMap(), result)
            "getRootInActiveWindow" -> executeAction("getRootInActiveWindow", emptyMap(), result)

            "tap" -> executeAction("tap", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "doubleTap" -> executeAction("doubleTap", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "longPress" -> executeAction("longPress", call.arguments as? Map<String, Any> ?: emptyMap(), result)

            "swipe" -> executeAction("swipe", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "swipeUp" -> executeAction("swipeUp", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "swipeDown" -> executeAction("swipeDown", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "swipeLeft" -> executeAction("swipeLeft", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "swipeRight" -> executeAction("swipeRight", call.arguments as? Map<String, Any> ?: emptyMap(), result)

            "scroll" -> executeAction("scroll", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "scrollUp" -> executeAction("scrollUp", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "scrollDown" -> executeAction("scrollDown", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "scrollLeft" -> executeAction("scrollLeft", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "scrollRight" -> executeAction("scrollRight", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "fling" -> executeAction("fling", call.arguments as? Map<String, Any> ?: emptyMap(), result)

            "pinch" -> executeAction("pinch", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "zoom" -> executeAction("zoom", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "twoFingerSwipe" -> executeAction("twoFingerSwipe", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "twoFingerTap" -> executeAction("twoFingerTap", call.arguments as? Map<String, Any> ?: emptyMap(), result)

            "threeFingerSwipe" -> executeAction("threeFingerSwipe", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "fourFingerSwipe" -> executeAction("fourFingerSwipe", call.arguments as? Map<String, Any> ?: emptyMap(), result)

            "drag" -> executeAction("drag", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "dragAndDrop" -> executeAction("dragAndDrop", call.arguments as? Map<String, Any> ?: emptyMap(), result)

            "pressBack" -> executeAction("pressBack", emptyMap(), result)
            "pressHome" -> executeAction("pressHome", emptyMap(), result)
            "pressRecents" -> executeAction("pressRecents", emptyMap(), result)
            "pressPowerDialog" -> executeAction("pressPowerDialog", emptyMap(), result)
            "pressNotifications" -> executeAction("pressNotifications", emptyMap(), result)
            "pressQuickSettings" -> executeAction("pressQuickSettings", emptyMap(), result)
            "pressEnter" -> executeAction("pressEnter", emptyMap(), result)
            "pressTab" -> executeAction("pressTab", emptyMap(), result)
            "pressEscape" -> executeAction("pressEscape", emptyMap(), result)
            "pressDelete" -> executeAction("pressDelete", emptyMap(), result)
            "pressVolumeUp" -> executeAction("pressVolumeUp", emptyMap(), result)
            "pressVolumeDown" -> executeAction("pressVolumeDown", emptyMap(), result)

            "inputText" -> executeAction("inputText", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "pasteText" -> executeAction("pasteText", emptyMap(), result)
            "clearText" -> executeAction("clearText", emptyMap(), result)

            "clickNodeById" -> executeAction("clickNodeById", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "clickNodeByText" -> executeAction("clickNodeByText", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "findNodesByText" -> executeAction("findNodesByText", call.arguments as? Map<String, Any> ?: emptyMap(), result)
            "findNodesById" -> executeAction("findNodesById", call.arguments as? Map<String, Any> ?: emptyMap(), result)

            else -> result.notImplemented()
        }
    }

    private fun executeAction(action: String, arguments: Map<String, Any>, result: Result) {
        val service = ControlKitAccessibilityService.instance
        if (service == null) {
            result.error(
                "SERVICE_NOT_RUNNING",
                "Accessibility Service is not active. Please enable it in Settings > Accessibility.",
                null
            )
            return
        }

        service.executeAction(action, arguments, result)
    }
}
