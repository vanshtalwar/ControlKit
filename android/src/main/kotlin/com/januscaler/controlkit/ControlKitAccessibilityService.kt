package com.januscaler.controlkit

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.graphics.Path
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import io.flutter.plugin.common.MethodChannel

class ControlKitAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "ControlKitAccessibility"
        
        @Volatile
        var instance: ControlKitAccessibilityService? = null
            private set
        
        @Volatile
        var methodChannel: MethodChannel? = null

        fun isRunning(): Boolean = instance != null

        fun isAccessibilityPermissionGranted(context: Context): Boolean {
            val expectedServiceName = "${context.packageName}/${ControlKitAccessibilityService::class.java.canonicalName}"
            val enabledServices = Settings.Secure.getString(
                context.contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
            ) ?: return false
            
            return enabledServices.contains(expectedServiceName)
        }

        fun getAccessibilitySettingsIntent(): Intent {
            return Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        Log.d(TAG, "ControlKitAccessibilityService connected")
        methodChannel?.invokeMethod("onServiceConnected", null)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        when (event?.eventType) {
            AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED -> {
                val packageName = event.packageName?.toString()
                val className = event.className?.toString()
                Log.d(TAG, "Window changed: $packageName / $className")
            }
            AccessibilityEvent.TYPE_VIEW_CLICKED -> {}
            AccessibilityEvent.TYPE_VIEW_FOCUSED -> {}
            AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED -> {}
        }
    }

    override fun onInterrupt() {
        Log.w(TAG, "ControlKitAccessibilityService interrupted")
    }

    override fun onDestroy() {
        super.onDestroy()
        Log.d(TAG, "ControlKitAccessibilityService destroyed")
        methodChannel?.invokeMethod("onServiceDisconnected", null)
        instance = null
    }

    fun executeAction(action: String, arguments: Map<String, Any>, result: MethodChannel.Result) {
        if (instance == null) {
            result.error("SERVICE_NOT_RUNNING", "Accessibility Service is not active", null)
            return
        }

        try {
            when (action) {
                "tap" -> performTap(arguments, result)
                "doubleTap" -> performDoubleTap(arguments, result)
                "longPress" -> performLongPress(arguments, result)
                
                "swipe" -> performSwipe(arguments, result)
                "swipeUp" -> performSwipeDirection("up", arguments, result)
                "swipeDown" -> performSwipeDirection("down", arguments, result)
                "swipeLeft" -> performSwipeDirection("left", arguments, result)
                "swipeRight" -> performSwipeDirection("right", arguments, result)
                
                "scroll" -> performScroll(arguments, result)
                "scrollUp" -> performScrollDirection("up", arguments, result)
                "scrollDown" -> performScrollDirection("down", arguments, result)
                "scrollLeft" -> performScrollDirection("left", arguments, result)
                "scrollRight" -> performScrollDirection("right", arguments, result)
                "fling" -> performFling(arguments, result)
                
                "pinch" -> performPinch(arguments, result)
                "zoom" -> performZoom(arguments, result)
                "twoFingerSwipe" -> performTwoFingerSwipe(arguments, result)
                "twoFingerTap" -> performTwoFingerTap(arguments, result)
                
                "threeFingerSwipe" -> performMultiFingerSwipe(3, arguments, result)
                "fourFingerSwipe" -> performMultiFingerSwipe(4, arguments, result)
                
                "drag" -> performDrag(arguments, result)
                "dragAndDrop" -> performDragAndDrop(arguments, result)
                
                "pressBack" -> pressBack(result)
                "pressHome" -> pressHome(result)
                "pressRecents" -> pressRecents(result)
                "pressPowerDialog" -> pressPowerDialog(result)
                "pressNotifications" -> pressNotifications(result)
                "pressQuickSettings" -> pressQuickSettings(result)
                "pressEnter" -> pressEnter(result)
                "pressTab" -> pressTab(result)
                "pressEscape" -> pressEscape(result)
                "pressDelete" -> pressDelete(result)
                "pressVolumeUp" -> pressVolumeUp(result)
                "pressVolumeDown" -> pressVolumeDown(result)
                
                "inputText" -> inputText(arguments, result)
                "pasteText" -> pasteText(result)
                "clearText" -> clearText(result)
                
                "getScreenSize" -> getScreenSize(result)
                "getRootInActiveWindow" -> getRootInActiveWindow(result)
                
                "clickNodeById" -> clickNodeById(arguments, result)
                "clickNodeByText" -> clickNodeByText(arguments, result)
                "findNodesByText" -> findNodesByText(arguments, result)
                "findNodesById" -> findNodesById(arguments, result)
                
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error executing action: $action", e)
            result.error("ACTION_ERROR", e.message, e.stackTraceToString())
        }
    }

    private fun performTap(args: Map<String, Any>, result: MethodChannel.Result) {
        val x = ((args["x"] as? Number) ?: 0).toFloat()
        val y = ((args["y"] as? Number) ?: 0).toFloat()
        val duration = (args["duration"] as? Number)?.toLong() ?: 100L

        val path = Path().apply { moveTo(x, y) }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, duration))
            .build()

        dispatchGesture(gesture, createGestureCallback(result), null)
    }

    private fun performDoubleTap(args: Map<String, Any>, result: MethodChannel.Result) {
        val x = ((args["x"] as? Number) ?: 0).toFloat()
        val y = ((args["y"] as? Number) ?: 0).toFloat()
        val delay = (args["delay"] as? Number)?.toLong() ?: 100L

        val path = Path().apply { moveTo(x, y) }
        
        val builder = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 50))
            .addStroke(GestureDescription.StrokeDescription(path, 50 + delay, 50))

        dispatchGesture(builder.build(), createGestureCallback(result), null)
    }

    private fun performLongPress(args: Map<String, Any>, result: MethodChannel.Result) {
        val x = ((args["x"] as? Number) ?: 0).toFloat()
        val y = ((args["y"] as? Number) ?: 0).toFloat()
        val duration = (args["duration"] as? Number)?.toLong() ?: 800L

        val path = Path().apply { moveTo(x, y) }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, duration))
            .build()

        dispatchGesture(gesture, createGestureCallback(result), null)
    }

    private fun performSwipe(args: Map<String, Any>, result: MethodChannel.Result) {
        val startX = ((args["startX"] as? Number) ?: 0).toFloat()
        val startY = ((args["startY"] as? Number) ?: 0).toFloat()
        val endX = ((args["endX"] as? Number) ?: 0).toFloat()
        val endY = ((args["endY"] as? Number) ?: 0).toFloat()
        val duration = (args["duration"] as? Number)?.toLong() ?: 300L

        val path = Path().apply {
            moveTo(startX, startY)
            lineTo(endX, endY)
        }

        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, duration))
            .build()

        dispatchGesture(gesture, createGestureCallback(result), null)
    }

    private fun performSwipeDirection(
        direction: String,
        args: Map<String, Any>,
        result: MethodChannel.Result
    ) {
        val startX = (args["startX"] as? Number)?.toFloat() ?: 0f
        val startY = (args["startY"] as? Number)?.toFloat() ?: 0f
        val distance = (args["distance"] as? Number)?.toFloat() ?: 500f
        val duration = (args["duration"] as? Number)?.toLong() ?: 300L
        
        val displayMetrics = resources.displayMetrics
        val screenWidth = displayMetrics.widthPixels.toFloat()
        val screenHeight = displayMetrics.heightPixels.toFloat()
        
        val actualStartX = if (startX == 0f) screenWidth / 2 else startX
        val actualStartY = if (startY == 0f) screenHeight / 2 else startY

        val (endX, endY) = when (direction) {
            "up" -> actualStartX to (actualStartY - distance)
            "down" -> actualStartX to (actualStartY + distance)
            "left" -> (actualStartX - distance) to actualStartY
            "right" -> (actualStartX + distance) to actualStartY
            else -> actualStartX to actualStartY
        }

        performSwipe(mapOf(
            "startX" to actualStartX,
            "startY" to actualStartY,
            "endX" to endX,
            "endY" to endY,
            "duration" to duration
        ), result)
    }

    private fun performScroll(args: Map<String, Any>, result: MethodChannel.Result) {
        performSwipe(args, result)
    }

    private fun performScrollDirection(
        direction: String,
        args: Map<String, Any>,
        result: MethodChannel.Result
    ) {
        val modifiedArgs = args.toMutableMap()
        modifiedArgs["duration"] = (args["duration"] as? Number)?.toLong() ?: 500L
        performSwipeDirection(direction, modifiedArgs, result)
    }

    private fun performFling(args: Map<String, Any>, result: MethodChannel.Result) {
        val modifiedArgs = args.toMutableMap()
        modifiedArgs["duration"] = (args["duration"] as? Number)?.toLong() ?: 100L
        performSwipe(modifiedArgs, result)
    }

    private fun performPinch(args: Map<String, Any>, result: MethodChannel.Result) {
        val centerX = ((args["centerX"] as? Number) ?: 0).toFloat()
        val centerY = ((args["centerY"] as? Number) ?: 0).toFloat()
        val distance = (args["distance"] as? Number)?.toFloat() ?: 200f
        val duration = (args["duration"] as? Number)?.toLong() ?: 500L

        val finger1Path = Path().apply {
            moveTo(centerX - distance / 2, centerY)
            lineTo(centerX - distance / 4, centerY)
        }

        val finger2Path = Path().apply {
            moveTo(centerX + distance / 2, centerY)
            lineTo(centerX + distance / 4, centerY)
        }

        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(finger1Path, 0, duration))
            .addStroke(GestureDescription.StrokeDescription(finger2Path, 0, duration))
            .build()

        dispatchGesture(gesture, createGestureCallback(result), null)
    }

    private fun performZoom(args: Map<String, Any>, result: MethodChannel.Result) {
        val centerX = ((args["centerX"] as? Number) ?: 0).toFloat()
        val centerY = ((args["centerY"] as? Number) ?: 0).toFloat()
        val distance = (args["distance"] as? Number)?.toFloat() ?: 200f
        val duration = (args["duration"] as? Number)?.toLong() ?: 500L

        val finger1Path = Path().apply {
            moveTo(centerX - distance / 4, centerY)
            lineTo(centerX - distance / 2, centerY)
        }

        val finger2Path = Path().apply {
            moveTo(centerX + distance / 4, centerY)
            lineTo(centerX + distance / 2, centerY)
        }

        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(finger1Path, 0, duration))
            .addStroke(GestureDescription.StrokeDescription(finger2Path, 0, duration))
            .build()

        dispatchGesture(gesture, createGestureCallback(result), null)
    }

    private fun performTwoFingerSwipe(args: Map<String, Any>, result: MethodChannel.Result) {
        val startX = ((args["startX"] as? Number) ?: 0).toFloat()
        val startY = ((args["startY"] as? Number) ?: 0).toFloat()
        val endX = ((args["endX"] as? Number) ?: 0).toFloat()
        val endY = ((args["endY"] as? Number) ?: 0).toFloat()
        val spacing = (args["spacing"] as? Number)?.toFloat() ?: 100f
        val duration = (args["duration"] as? Number)?.toLong() ?: 300L

        val finger1Path = Path().apply {
            moveTo(startX, startY - spacing / 2)
            lineTo(endX, endY - spacing / 2)
        }

        val finger2Path = Path().apply {
            moveTo(startX, startY + spacing / 2)
            lineTo(endX, endY + spacing / 2)
        }

        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(finger1Path, 0, duration))
            .addStroke(GestureDescription.StrokeDescription(finger2Path, 0, duration))
            .build()

        dispatchGesture(gesture, createGestureCallback(result), null)
    }

    private fun performTwoFingerTap(args: Map<String, Any>, result: MethodChannel.Result) {
        val x = ((args["x"] as? Number) ?: 0).toFloat()
        val y = ((args["y"] as? Number) ?: 0).toFloat()
        val spacing = (args["spacing"] as? Number)?.toFloat() ?: 100f
        val duration = (args["duration"] as? Number)?.toLong() ?: 100L

        val finger1Path = Path().apply { moveTo(x, y - spacing / 2) }
        val finger2Path = Path().apply { moveTo(x, y + spacing / 2) }

        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(finger1Path, 0, duration))
            .addStroke(GestureDescription.StrokeDescription(finger2Path, 0, duration))
            .build()

        dispatchGesture(gesture, createGestureCallback(result), null)
    }

    private fun performMultiFingerSwipe(
        fingerCount: Int,
        args: Map<String, Any>,
        result: MethodChannel.Result
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            result.error("UNSUPPORTED", "Multi-finger gestures require Android 8.0+", null)
            return
        }

        val displayMetrics = resources.displayMetrics
        val screenWidth = displayMetrics.widthPixels.toFloat()
        val screenHeight = displayMetrics.heightPixels.toFloat()

        val startX = (args["startX"] as? Number)?.toFloat() ?: screenWidth / 2
        val startY = (args["startY"] as? Number)?.toFloat() ?: screenHeight / 2
        val direction = args["direction"] as? String ?: "up"
        val distance = (args["distance"] as? Number)?.toFloat() ?: 300f
        val duration = (args["duration"] as? Number)?.toLong() ?: 300L
        val spacing = (args["spacing"] as? Number)?.toFloat() ?: 80f

        val builder = GestureDescription.Builder()
        
        for (i in 0 until fingerCount) {
            val offset = (i - (fingerCount - 1) / 2f) * spacing
            val path = Path().apply {
                val fingerStartY = startY + offset
                val fingerEndY = when (direction) {
                    "up" -> fingerStartY - distance
                    "down" -> fingerStartY + distance
                    else -> fingerStartY
                }
                moveTo(startX, fingerStartY)
                lineTo(startX, fingerEndY)
            }
            builder.addStroke(GestureDescription.StrokeDescription(path, 0, duration))
        }

        dispatchGesture(builder.build(), createGestureCallback(result), null)
    }

    private fun performDrag(args: Map<String, Any>, result: MethodChannel.Result) {
        val startX = ((args["startX"] as? Number) ?: 0).toFloat()
        val startY = ((args["startY"] as? Number) ?: 0).toFloat()
        val endX = ((args["endX"] as? Number) ?: 0).toFloat()
        val endY = ((args["endY"] as? Number) ?: 0).toFloat()
        val duration = (args["duration"] as? Number)?.toLong() ?: 500L

        val path = Path().apply {
            moveTo(startX, startY)
            lineTo(endX, endY)
        }

        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, duration))
            .build()

        dispatchGesture(gesture, createGestureCallback(result), null)
    }

    private fun performDragAndDrop(args: Map<String, Any>, result: MethodChannel.Result) {
        val startX = ((args["startX"] as? Number) ?: 0).toFloat()
        val startY = ((args["startY"] as? Number) ?: 0).toFloat()
        val endX = ((args["endX"] as? Number) ?: 0).toFloat()
        val endY = ((args["endY"] as? Number) ?: 0).toFloat()
        val holdDuration = (args["holdDuration"] as? Number)?.toLong() ?: 500L
        val dragDuration = (args["dragDuration"] as? Number)?.toLong() ?: 500L

        val totalDuration = holdDuration + dragDuration + 100L
        val path = Path().apply {
            moveTo(startX, startY)
            lineTo(startX, startY)
            lineTo(endX, endY)
        }

        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, totalDuration))
            .build()

        dispatchGesture(gesture, createGestureCallback(result), null)
    }

    private fun pressBack(result: MethodChannel.Result) {
        val success = performGlobalAction(GLOBAL_ACTION_BACK)
        if (success) result.success(true)
        else result.error("ACTION_FAILED", "Failed to press back", null)
    }

    private fun pressHome(result: MethodChannel.Result) {
        val success = performGlobalAction(GLOBAL_ACTION_HOME)
        if (success) result.success(true)
        else result.error("ACTION_FAILED", "Failed to press home", null)
    }

    private fun pressRecents(result: MethodChannel.Result) {
        val success = performGlobalAction(GLOBAL_ACTION_RECENTS)
        if (success) result.success(true)
        else result.error("ACTION_FAILED", "Failed to open recents", null)
    }

    private fun pressPowerDialog(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            val success = performGlobalAction(GLOBAL_ACTION_POWER_DIALOG)
            if (success) result.success(true)
            else result.error("ACTION_FAILED", "Failed to open power dialog", null)
        } else {
            result.error("UNSUPPORTED", "Power dialog requires Android 5.0+", null)
        }
    }

    private fun pressNotifications(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.JELLY_BEAN_MR2) {
            val success = performGlobalAction(GLOBAL_ACTION_NOTIFICATIONS)
            if (success) result.success(true)
            else result.error("ACTION_FAILED", "Failed to open notifications", null)
        } else {
            result.error("UNSUPPORTED", "Notifications action requires Android 4.3+", null)
        }
    }

    private fun pressQuickSettings(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.JELLY_BEAN_MR2) {
            val success = performGlobalAction(GLOBAL_ACTION_QUICK_SETTINGS)
            if (success) result.success(true)
            else result.error("ACTION_FAILED", "Failed to open quick settings", null)
        } else {
            result.error("UNSUPPORTED", "Quick settings requires Android 4.3+", null)
        }
    }

    private fun pressEnter(result: MethodChannel.Result) {
        performKeyEvent(result, android.view.KeyEvent.KEYCODE_ENTER)
    }

    private fun pressTab(result: MethodChannel.Result) {
        performKeyEvent(result, android.view.KeyEvent.KEYCODE_TAB)
    }

    private fun pressEscape(result: MethodChannel.Result) {
        performKeyEvent(result, android.view.KeyEvent.KEYCODE_ESCAPE)
    }

    private fun pressDelete(result: MethodChannel.Result) {
        performKeyEvent(result, android.view.KeyEvent.KEYCODE_DEL)
    }

    private fun pressVolumeUp(result: MethodChannel.Result) {
        performKeyEvent(result, android.view.KeyEvent.KEYCODE_VOLUME_UP)
    }

    private fun pressVolumeDown(result: MethodChannel.Result) {
        performKeyEvent(result, android.view.KeyEvent.KEYCODE_VOLUME_DOWN)
    }

    private fun performKeyEvent(result: MethodChannel.Result, keyCode: Int) {
        result.error("NOT_IMPLEMENTED", "Key events require focused element. Use tap on input field first.", null)
    }

    private fun inputText(args: Map<String, Any>, result: MethodChannel.Result) {
        val text = args["text"] as? String
        if (text.isNullOrEmpty()) {
            result.error("INVALID_ARGUMENT", "Text is required", null)
            return
        }

        val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        val clip = ClipData.newPlainText("controlkit_input", text)
        clipboard.setPrimaryClip(clip)

        val root = rootInActiveWindow ?: run {
            result.error("NO_FOCUS", "No active window found", null)
            return
        }

        val focusNode = root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
        if (focusNode != null) {
            val success = focusNode.performAction(AccessibilityNodeInfo.ACTION_PASTE)
            focusNode.recycle()
            if (success) result.success(true)
            else result.error("PASTE_FAILED", "Failed to paste text", null)
        } else {
            result.error("NO_FOCUS", "No focused input field found", null)
        }
        root.recycle()
    }

    private fun pasteText(result: MethodChannel.Result) {
        val root = rootInActiveWindow ?: run {
            result.error("NO_WINDOW", "No active window", null)
            return
        }

        val focusNode = root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
        if (focusNode != null) {
            val success = focusNode.performAction(AccessibilityNodeInfo.ACTION_PASTE)
            focusNode.recycle()
            result.success(success)
        } else {
            result.error("NO_FOCUS", "No focused input field", null)
        }
        root.recycle()
    }

    private fun clearText(result: MethodChannel.Result) {
        val root = rootInActiveWindow ?: run {
            result.error("NO_WINDOW", "No active window", null)
            return
        }

        val focusNode = root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
        if (focusNode != null) {
            focusNode.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, Bundle().apply {
                putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, "")
            })
            focusNode.recycle()
            result.success(true)
        } else {
            result.error("NO_FOCUS", "No focused input field", null)
        }
        root.recycle()
    }

    private fun getScreenSize(result: MethodChannel.Result) {
        val displayMetrics = resources.displayMetrics
        result.success(mapOf(
            "width" to displayMetrics.widthPixels,
            "height" to displayMetrics.heightPixels,
            "density" to displayMetrics.density,
            "scaledDensity" to displayMetrics.scaledDensity,
            "densityDpi" to displayMetrics.densityDpi
        ))
    }

    private fun getRootInActiveWindow(result: MethodChannel.Result) {
        val root = rootInActiveWindow
        if (root == null) {
            result.success(null)
            return
        }

        val nodeInfo = traverseNodeInfo(root)
        root.recycle()
        result.success(nodeInfo)
    }

    private fun traverseNodeInfo(node: AccessibilityNodeInfo): Map<String, Any?> {
        val bounds = Rect()
        node.getBoundsInScreen(bounds)

        val children = mutableListOf<Map<String, Any?>>()
        for (i in 0 until node.childCount) {
            node.getChild(i)?.let { child ->
                children.add(traverseNodeInfo(child))
                child.recycle()
            }
        }

        return mapOf(
            "packageName" to node.packageName?.toString(),
            "className" to node.className?.toString(),
            "text" to node.text?.toString(),
            "contentDescription" to node.contentDescription?.toString(),
            "viewIdResourceName" to node.viewIdResourceName,
            "bounds" to mapOf(
                "left" to bounds.left,
                "top" to bounds.top,
                "right" to bounds.right,
                "bottom" to bounds.bottom
            ),
            "isClickable" to node.isClickable,
            "isEnabled" to node.isEnabled,
            "isFocusable" to node.isFocusable,
            "isFocused" to node.isFocused,
            "isScrollable" to node.isScrollable,
            "isChecked" to node.isChecked,
            "childCount" to node.childCount,
            "children" to children.take(10)
        )
    }

    private fun clickNodeById(args: Map<String, Any>, result: MethodChannel.Result) {
        val id = args["id"] as? String
        if (id.isNullOrEmpty()) {
            result.error("INVALID_ARGUMENT", "Node ID is required", null)
            return
        }

        val root = rootInActiveWindow ?: run {
            result.error("NO_WINDOW", "No active window", null)
            return
        }

        val nodes = root.findAccessibilityNodeInfosByViewId(id)
        if (nodes.isNullOrEmpty()) {
            root.recycle()
            result.error("NODE_NOT_FOUND", "Node with ID '$id' not found", null)
            return
        }

        val node = nodes[0]
        val success = performClickOnNode(node)
        nodes.forEach { it.recycle() }
        root.recycle()
        
        result.success(success)
    }

    private fun clickNodeByText(args: Map<String, Any>, result: MethodChannel.Result) {
        val text = args["text"] as? String
        if (text.isNullOrEmpty()) {
            result.error("INVALID_ARGUMENT", "Text is required", null)
            return
        }

        val root = rootInActiveWindow ?: run {
            result.error("NO_WINDOW", "No active window", null)
            return
        }

        val nodes = root.findAccessibilityNodeInfosByText(text)
        if (nodes.isNullOrEmpty()) {
            root.recycle()
            result.error("NODE_NOT_FOUND", "Node with text '$text' not found", null)
            return
        }

        val node = nodes[0]
        val success = performClickOnNode(node)
        nodes.forEach { it.recycle() }
        root.recycle()
        
        result.success(success)
    }

    private fun findNodesByText(args: Map<String, Any>, result: MethodChannel.Result) {
        val text = args["text"] as? String
        if (text.isNullOrEmpty()) {
            result.error("INVALID_ARGUMENT", "Text is required", null)
            return
        }

        val root = rootInActiveWindow ?: run {
            result.error("NO_WINDOW", "No active window", null)
            return
        }

        val nodes = root.findAccessibilityNodeInfosByText(text)
        val nodeList = nodes.map { node ->
            val bounds = Rect()
            node.getBoundsInScreen(bounds)
            val info = mapOf(
                "text" to node.text?.toString(),
                "className" to node.className?.toString(),
                "viewIdResourceName" to node.viewIdResourceName,
                "bounds" to mapOf(
                    "left" to bounds.left,
                    "top" to bounds.top,
                    "right" to bounds.right,
                    "bottom" to bounds.bottom
                ),
                "isClickable" to node.isClickable
            )
            node.recycle()
            info
        }
        root.recycle()
        
        result.success(nodeList)
    }

    private fun findNodesById(args: Map<String, Any>, result: MethodChannel.Result) {
        val id = args["id"] as? String
        if (id.isNullOrEmpty()) {
            result.error("INVALID_ARGUMENT", "Node ID is required", null)
            return
        }

        val root = rootInActiveWindow ?: run {
            result.error("NO_WINDOW", "No active window", null)
            return
        }

        val nodes = root.findAccessibilityNodeInfosByViewId(id)
        val nodeList = nodes.map { node ->
            val bounds = Rect()
            node.getBoundsInScreen(bounds)
            val info = mapOf(
                "text" to node.text?.toString(),
                "className" to node.className?.toString(),
                "viewIdResourceName" to node.viewIdResourceName,
                "bounds" to mapOf(
                    "left" to bounds.left,
                    "top" to bounds.top,
                    "right" to bounds.right,
                    "bottom" to bounds.bottom
                ),
                "isClickable" to node.isClickable
            )
            node.recycle()
            info
        }
        root.recycle()
        
        result.success(nodeList)
    }

    private fun performClickOnNode(node: AccessibilityNodeInfo): Boolean {
        if (node.isClickable) {
            return node.performAction(AccessibilityNodeInfo.ACTION_CLICK)
        }

        var parent = node.parent
        while (parent != null) {
            if (parent.isClickable) {
                val success = parent.performAction(AccessibilityNodeInfo.ACTION_CLICK)
                parent.recycle()
                return success
            }
            val grandParent = parent.parent
            parent.recycle()
            parent = grandParent
        }

        val bounds = Rect()
        node.getBoundsInScreen(bounds)
        val centerX = ((bounds.left + bounds.right) / 2).toFloat()
        val centerY = ((bounds.top + bounds.bottom) / 2).toFloat()

        return dispatchGesture(
            GestureDescription.Builder()
                .addStroke(GestureDescription.StrokeDescription(
                    Path().apply { moveTo(centerX, centerY) }, 0, 100
                ))
                .build(),
            null, null
        )
    }

    private fun createGestureCallback(result: MethodChannel.Result): GestureResultCallback {
        return object : GestureResultCallback() {
            override fun onCompleted(gestureDescription: GestureDescription?) {
                result.success(true)
            }

            override fun onCancelled(gestureDescription: GestureDescription?) {
                result.error("GESTURE_CANCELLED", "Gesture was cancelled", null)
            }
        }
    }
}
