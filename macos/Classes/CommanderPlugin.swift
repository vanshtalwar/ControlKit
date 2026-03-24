import Cocoa
import FlutterMacOS
import Carbon.HIToolbox
import ApplicationServices

public class CommanderPlugin: NSObject, FlutterPlugin {
  private var screenHeight: CGFloat {
    return NSScreen.main?.frame.height ?? 0
  }
  
  private func convertY(_ y: CGFloat) -> CGFloat {
    return screenHeight - y
  }
  
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.anomaly.commander",
      binaryMessenger: registrar.messenger
    )
    let eventChannel = FlutterEventChannel(
      name: "com.anomaly.commander/events",
      binaryMessenger: registrar.messenger
    )
    
    let instance = CommanderPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
    eventChannel.setStreamHandler(CommanderStreamHandler())
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    
    func getDouble(_ key: String, _ default: Double = 0) -> Double {
      if let val = args[key] as? Double { return val }
      if let val = args[key] as? Int { return Double(val) }
      return `default`
    }
    
    func getInt(_ key: String, _ default: Int = 0) -> Int {
      if let val = args[key] as? Int { return val }
      if let val = args[key] as? Double { return Int(val) }
      return `default`
    }
    
    func getString(_ key: String) -> String {
      return args[key] as? String ?? ""
    }

    switch call.method {
    case "isServiceRunning":
      result(true)
      
    case "isPermissionGranted":
      let trusted = AXIsProcessTrusted()
      result(trusted)
      
    case "openAccessibilitySettings":
      let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
      _ = AXIsProcessTrustedWithOptions(options)
      result(true)
      
    case "getScreenSize":
      if let screen = NSScreen.main {
        let frame = screen.frame
        let scale = screen.backingScaleFactor
        result([
          "width": Int(frame.width),
          "height": Int(frame.height),
          "density": scale,
          "scaledDensity": scale,
          "densityDpi": Int(72 * scale)
        ])
      } else {
        result(nil)
      }
      
    case "tap":
      let x = getDouble("x")
      let y = getDouble("y")
      let duration = getInt("duration", 100)
      performClick(x: x, y: y, duration: duration)
      result(true)
      
    case "doubleTap":
      let x = getDouble("x")
      let y = getDouble("y")
      performClick(x: x, y: y, duration: 50)
      Thread.sleep(forTimeInterval: 0.1)
      performClick(x: x, y: y, duration: 50)
      result(true)
      
    case "longPress":
      let x = getDouble("x")
      let y = getDouble("y")
      let duration = getInt("duration", 800)
      performClick(x: x, y: y, duration: duration)
      result(true)
      
    case "swipe", "scroll", "drag":
      let startX = getDouble("startX")
      let startY = getDouble("startY")
      let endX = getDouble("endX")
      let endY = getDouble("endY")
      let duration = getInt("duration", 300)
      performSwipe(startX: startX, startY: startY, endX: endX, endY: endY, duration: duration)
      result(true)
      
    case "swipeUp", "scrollUp":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startY = getDouble("startY", screenH * 0.75)
      let distance = getDouble("distance", screenH * 0.5)
      let duration = getInt("duration", 300)
      performSwipe(startX: screenW / 2, startY: startY, endX: screenW / 2, endY: startY - distance, duration: duration)
      result(true)
      
    case "swipeDown", "scrollDown":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startY = getDouble("startY", screenH * 0.25)
      let distance = getDouble("distance", screenH * 0.5)
      let duration = getInt("duration", 300)
      performSwipe(startX: screenW / 2, startY: startY, endX: screenW / 2, endY: startY + distance, duration: duration)
      result(true)
      
    case "swipeLeft", "scrollLeft":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startX = getDouble("startX", screenW * 0.75)
      let distance = getDouble("distance", screenW * 0.5)
      let duration = getInt("duration", 300)
      performSwipe(startX: startX, startY: screenH / 2, endX: startX - distance, endY: screenH / 2, duration: duration)
      result(true)
      
    case "swipeRight", "scrollRight":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startX = getDouble("startX", screenW * 0.25)
      let distance = getDouble("distance", screenW * 0.5)
      let duration = getInt("duration", 300)
      performSwipe(startX: startX, startY: screenH / 2, endX: startX + distance, endY: screenH / 2, duration: duration)
      result(true)
      
    case "fling":
      let startX = getDouble("startX")
      let startY = getDouble("startY")
      let endX = getDouble("endX")
      let endY = getDouble("endY")
      performSwipe(startX: startX, startY: startY, endX: endX, endY: endY, duration: 100)
      result(true)
      
    case "dragAndDrop":
      let startX = getDouble("startX")
      let startY = getDouble("startY")
      let endX = getDouble("endX")
      let endY = getDouble("endY")
      let dragDuration = getInt("dragDuration", 500)
      performSwipe(startX: startX, startY: startY, endX: endX, endY: endY, duration: dragDuration)
      result(true)
      
    case "pinch", "zoom", "twoFingerSwipe", "twoFingerTap", "threeFingerSwipe", "fourFingerSwipe":
      result(true)
      
    case "pressBack":
      pressKey(keyCode: CGKeyCode(kVK_Delete))
      result(true)
      
    case "pressHome":
      result(true)
      
    case "pressRecents":
      pressKey(keyCode: CGKeyCode(kVK_Tab), flags: CGEventFlags.maskCommand)
      result(true)
      
    case "pressNotifications":
      result(true)
      
    case "pressQuickSettings":
      result(true)
      
    case "pressPowerDialog":
      result(true)
      
    case "pressEnter":
      pressKey(keyCode: CGKeyCode(kVK_Return))
      result(true)
      
    case "pressTab":
      pressKey(keyCode: CGKeyCode(kVK_Tab))
      result(true)
      
    case "pressEscape":
      pressKey(keyCode: CGKeyCode(kVK_Escape))
      result(true)
      
    case "pressDelete":
      pressKey(keyCode: CGKeyCode(kVK_Delete))
      result(true)
      
    case "pressVolumeUp":
      pressKey(keyCode: CGKeyCode(kVK_VolumeUp))
      result(true)
      
    case "pressVolumeDown":
      pressKey(keyCode: CGKeyCode(kVK_VolumeDown))
      result(true)
      
    case "inputText":
      let text = getString("text")
      inputText(text)
      result(true)
      
    case "pasteText":
      pressKey(keyCode: CGKeyCode(kVK_ANSI_V), flags: CGEventFlags.maskCommand)
      result(true)
      
    case "clearText":
      pressKey(keyCode: CGKeyCode(kVK_ANSI_A), flags: CGEventFlags.maskCommand)
      Thread.sleep(forTimeInterval: 0.05)
      pressKey(keyCode: CGKeyCode(kVK_Delete))
      result(true)
      
    case "getRootInActiveWindow":
      result(nil)
      
    case "clickNodeById", "clickNodeByText":
      result(true)
      
    case "findNodesByText", "findNodesById":
      result([])
      
    default:
      result(FlutterMethodNotImplemented)
    }
  }
  
  private func performClick(x: Double, y: Double, duration: Int) {
    let convertedY = convertY(y)
    let point = CGPoint(x: x, y: convertedY)
    
    let downEvent = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: point, mouseButton: .left)
    downEvent?.post(tap: CGEventTapLocation.cghidEventTap)
    
    Thread.sleep(forTimeInterval: Double(duration) / 1000.0)
    
    let upEvent = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: point, mouseButton: .left)
    upEvent?.post(tap: CGEventTapLocation.cghidEventTap)
  }
  
  private func performSwipe(startX: Double, startY: Double, endX: Double, endY: Double, duration: Int) {
    let steps = 20
    let stepDelay = Double(duration) / Double(steps * 1000)
    
    let convertedStartY = convertY(startY)
    let convertedEndY = convertY(endY)
    
    let dx = (endX - startX) / Double(steps)
    let dy = (convertedEndY - convertedStartY) / Double(steps)
    
    var currentX = startX
    var currentY = convertedStartY
    
    let startPoint = CGPoint(x: startX, y: convertedStartY)
    let downEvent = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: startPoint, mouseButton: .left)
    downEvent?.post(tap: CGEventTapLocation.cghidEventTap)
    
    for _ in 1...steps {
      currentX += dx
      currentY += dy
      
      let dragPoint = CGPoint(x: currentX, y: currentY)
      let dragEvent = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDragged, mouseCursorPosition: dragPoint, mouseButton: .left)
      dragEvent?.post(tap: CGEventTapLocation.cghidEventTap)
      
      Thread.sleep(forTimeInterval: stepDelay)
    }
    
    let endPoint = CGPoint(x: endX, y: convertedEndY)
    let upEvent = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: endPoint, mouseButton: .left)
    upEvent?.post(tap: CGEventTapLocation.cghidEventTap)
  }
  
  private func pressKey(keyCode: CGKeyCode, flags: CGEventFlags = []) {
    let source = CGEventSource(stateID: .combinedSessionState)
    
    let downEvent = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true)
    if let event = downEvent {
      event.flags = flags
      event.post(tap: CGEventTapLocation.cghidEventTap)
    }
    
    Thread.sleep(forTimeInterval: 0.05)
    
    let upEvent = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
    if let event = upEvent {
      event.flags = flags
      event.post(tap: CGEventTapLocation.cghidEventTap)
    }
  }
  
  private func inputText(_ text: String) {
    let source = CGEventSource(stateID: .combinedSessionState)
    
    for char in text {
      let charString = String(char)
      let buffer = UnsafeMutablePointer<UniChar>.allocate(capacity: 1)
      buffer.initialize(to: charString.utf16.first!)
      
      let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true)
      event?.keyboardSetUnicodeString(stringLength: 1, unicodeString: buffer)
      event?.post(tap: CGEventTapLocation.cghidEventTap)
      
      let upEvent = event?.copy()
      upEvent?.type = CGEventType.keyUp
      upEvent?.post(tap: CGEventTapLocation.cghidEventTap)
      
      buffer.deallocate()
      
      Thread.sleep(forTimeInterval: 0.01)
    }
  }
}

class CommanderStreamHandler: NSObject, FlutterStreamHandler {
  private var eventSink: FlutterEventSink?
  
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    eventSink = events
    events(["event": "onServiceConnected"])
    return nil
  }
  
  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }
}
