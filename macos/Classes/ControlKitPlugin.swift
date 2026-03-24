import Cocoa
import FlutterMacOS
import Carbon.HIToolbox
import ApplicationServices

public class ControlKitPlugin: NSObject, FlutterPlugin {
  private enum MediaKey {
    static let volumeUp: Int32 = 0
    static let volumeDown: Int32 = 1
    static let brightnessUp: Int32 = 2
    static let brightnessDown: Int32 = 3
  }

  private var screenHeight: CGFloat {
    return NSScreen.main?.frame.height ?? 0
  }
  
  private func convertY(_ y: CGFloat) -> CGFloat {
    return screenHeight - y
  }
  
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.januscaler.controlkit",
      binaryMessenger: registrar.messenger
    )
    let eventChannel = FlutterEventChannel(
      name: "com.januscaler.controlkit/events",
      binaryMessenger: registrar.messenger
    )
    
    let instance = ControlKitPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
    eventChannel.setStreamHandler(ControlKitStreamHandler())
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
      
    case "swipe", "drag":
      let startX = getDouble("startX")
      let startY = getDouble("startY")
      let endX = getDouble("endX")
      let endY = getDouble("endY")
      let duration = getInt("duration", 300)
      performSwipe(startX: startX, startY: startY, endX: endX, endY: endY, duration: duration)
      result(true)

    case "scroll":
      let startX = getDouble("startX")
      let startY = getDouble("startY")
      let endX = getDouble("endX")
      let endY = getDouble("endY")
      let duration = getInt("duration", 500)
      performScroll(
        x: startX,
        y: startY,
        deltaX: endX - startX,
        deltaY: endY - startY,
        duration: duration
      )
      result(true)
      
    case "swipeUp":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startY = getDouble("startY", screenH * 0.75)
      let distance = getDouble("distance", screenH * 0.5)
      let duration = getInt("duration", 300)
      performSwipe(startX: screenW / 2, startY: startY, endX: screenW / 2, endY: startY - distance, duration: duration)
      result(true)

    case "scrollUp":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startY = getDouble("startY", screenH * 0.75)
      let distance = getDouble("distance", screenH * 0.5)
      let duration = getInt("duration", 500)
      performScroll(x: screenW / 2, y: startY, deltaX: 0, deltaY: -distance, duration: duration)
      result(true)
      
    case "swipeDown":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startY = getDouble("startY", screenH * 0.25)
      let distance = getDouble("distance", screenH * 0.5)
      let duration = getInt("duration", 300)
      performSwipe(startX: screenW / 2, startY: startY, endX: screenW / 2, endY: startY + distance, duration: duration)
      result(true)

    case "scrollDown":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startY = getDouble("startY", screenH * 0.25)
      let distance = getDouble("distance", screenH * 0.5)
      let duration = getInt("duration", 500)
      performScroll(x: screenW / 2, y: startY, deltaX: 0, deltaY: distance, duration: duration)
      result(true)
      
    case "swipeLeft":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startX = getDouble("startX", screenW * 0.75)
      let distance = getDouble("distance", screenW * 0.5)
      let duration = getInt("duration", 300)
      performSwipe(startX: startX, startY: screenH / 2, endX: startX - distance, endY: screenH / 2, duration: duration)
      result(true)

    case "scrollLeft":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startX = getDouble("startX", screenW * 0.75)
      let distance = getDouble("distance", screenW * 0.5)
      let duration = getInt("duration", 500)
      performScroll(x: startX, y: screenH / 2, deltaX: -distance, deltaY: 0, duration: duration)
      result(true)
      
    case "swipeRight":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startX = getDouble("startX", screenW * 0.25)
      let distance = getDouble("distance", screenW * 0.5)
      let duration = getInt("duration", 300)
      performSwipe(startX: startX, startY: screenH / 2, endX: startX + distance, endY: screenH / 2, duration: duration)
      result(true)

    case "scrollRight":
      let screenH = Double(NSScreen.main!.frame.height)
      let screenW = Double(NSScreen.main!.frame.width)
      let startX = getDouble("startX", screenW * 0.25)
      let distance = getDouble("distance", screenW * 0.5)
      let duration = getInt("duration", 500)
      performScroll(x: startX, y: screenH / 2, deltaX: distance, deltaY: 0, duration: duration)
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
      
    case "threeFingerSwipe":
      if handleThreeFingerSwipe(direction: getString("direction").lowercased()) {
        result(true)
      } else {
        result(
          FlutterError(
            code: "ACTION_FAILED",
            message: "Failed to perform macOS three-finger workspace shortcut.",
            details: nil
          )
        )
      }

    case "pinch", "zoom", "twoFingerSwipe", "twoFingerTap", "fourFingerSwipe":
      result(true)
      
    case "pressBack":
      pressKey(keyCode: CGKeyCode(kVK_ANSI_LeftBracket), flags: .maskCommand)
      result(true)
      
    case "pressHome":
      result(
        FlutterError(
          code: "UNSUPPORTED_ACTION",
          message: "pressHome is not supported on macOS.",
          details: nil
        )
      )
      
    case "pressRecents":
      pressKey(keyCode: CGKeyCode(kVK_Tab), flags: .maskCommand)
      result(true)

    case "showWorkspaces":
      if pressSystemEventsKeyCode(126, modifiers: ["control down"]) {
        result(true)
      } else {
        result(
          FlutterError(
            code: "ACTION_FAILED",
            message: "Failed to open Mission Control on macOS.",
            details: nil
          )
        )
      }

    case "switchWorkspaceLeft":
      if pressSystemEventsKeyCode(123, modifiers: ["control down"]) {
        result(true)
      } else {
        result(
          FlutterError(
            code: "ACTION_FAILED",
            message: "Failed to switch workspace left on macOS.",
            details: nil
          )
        )
      }

    case "switchWorkspaceRight":
      if pressSystemEventsKeyCode(124, modifiers: ["control down"]) {
        result(true)
      } else {
        result(
          FlutterError(
            code: "ACTION_FAILED",
            message: "Failed to switch workspace right on macOS.",
            details: nil
          )
        )
      }
      
    case "pressNotifications":
      result(
        FlutterError(
          code: "UNSUPPORTED_ACTION",
          message: "pressNotifications is not supported on macOS.",
          details: nil
        )
      )
      
    case "pressQuickSettings":
      if openControlCenter() {
        result(true)
      } else {
        result(
          FlutterError(
            code: "ACTION_FAILED",
            message: "Failed to open macOS Control Center.",
            details: nil
          )
        )
      }
      
    case "pressPowerDialog":
      result(
        FlutterError(
          code: "UNSUPPORTED_ACTION",
          message: "pressPowerDialog is not supported on macOS.",
          details: nil
        )
      )
      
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
      pressMediaKey(MediaKey.volumeUp)
      result(true)
      
    case "pressVolumeDown":
      pressMediaKey(MediaKey.volumeDown)
      result(true)

    case "pressBrightnessUp":
      pressMediaKey(MediaKey.brightnessUp)
      result(true)

    case "pressBrightnessDown":
      pressMediaKey(MediaKey.brightnessDown)
      result(true)
      
    case "inputText":
      let text = getString("text")
      inputText(text)
      result(true)
      
    case "pasteText":
      pressKey(keyCode: CGKeyCode(kVK_ANSI_V), flags: .maskCommand)
      result(true)
      
    case "clearText":
      pressKey(keyCode: CGKeyCode(kVK_ANSI_A), flags: .maskCommand)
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

  private func handleThreeFingerSwipe(direction: String) -> Bool {
    switch direction {
    case "up":
      return pressSystemEventsKeyCode(126, modifiers: ["control down"])
    case "left":
      return pressSystemEventsKeyCode(123, modifiers: ["control down"])
    case "right":
      return pressSystemEventsKeyCode(124, modifiers: ["control down"])
    case "down":
      return pressSystemEventsKeyCode(125, modifiers: ["control down"])
    default:
      return false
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

  private func performScroll(x: Double, y: Double, deltaX: Double, deltaY: Double, duration: Int) {
    let steps = max(1, min(20, duration / 25))
    let stepDelay = Double(max(duration, 1)) / Double(steps * 1000)
    let verticalPerStep = Int(round(-deltaY / Double(steps) / 10.0))
    let horizontalPerStep = Int(round(deltaX / Double(steps) / 10.0))

    let point = CGPoint(x: x, y: convertY(y))
    CGWarpMouseCursorPosition(point)

    for _ in 0..<steps {
      guard let scrollEvent = CGEvent(
        scrollWheelEvent2Source: nil,
        units: .line,
        wheelCount: 2,
        wheel1: Int32(verticalPerStep),
        wheel2: Int32(horizontalPerStep),
        wheel3: 0
      ) else {
        continue
      }

      scrollEvent.location = point
      scrollEvent.post(tap: .cghidEventTap)
      Thread.sleep(forTimeInterval: stepDelay)
    }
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

  private func flags(for modifierKeyCodes: [CGKeyCode]) -> CGEventFlags {
    var flags: CGEventFlags = []

    for keyCode in modifierKeyCodes {
      switch Int(keyCode) {
      case kVK_Command, kVK_RightCommand:
        flags.insert(.maskCommand)
      case kVK_Shift, kVK_RightShift:
        flags.insert(.maskShift)
      case kVK_Control, kVK_RightControl:
        flags.insert(.maskControl)
      case kVK_Option, kVK_RightOption:
        flags.insert(.maskAlternate)
      default:
        break
      }
    }

    return flags
  }

  private func pressKeyChord(modifierKeyCodes: [CGKeyCode], keyCode: CGKeyCode) {
    let source = CGEventSource(stateID: .combinedSessionState)
    var activeModifierKeyCodes: [CGKeyCode] = []

    for modifierKeyCode in modifierKeyCodes {
      let modifierDownEvent = CGEvent(
        keyboardEventSource: source,
        virtualKey: modifierKeyCode,
        keyDown: true
      )
      activeModifierKeyCodes.append(modifierKeyCode)
      modifierDownEvent?.flags = flags(for: activeModifierKeyCodes)
      modifierDownEvent?.post(tap: .cghidEventTap)
      Thread.sleep(forTimeInterval: 0.01)
    }

    let keyDownEvent = CGEvent(
      keyboardEventSource: source,
      virtualKey: keyCode,
      keyDown: true
    )
    keyDownEvent?.flags = flags(for: activeModifierKeyCodes)
    keyDownEvent?.post(tap: .cghidEventTap)
    Thread.sleep(forTimeInterval: 0.08)

    let keyUpEvent = CGEvent(
      keyboardEventSource: source,
      virtualKey: keyCode,
      keyDown: false
    )
    keyUpEvent?.flags = flags(for: activeModifierKeyCodes)
    keyUpEvent?.post(tap: .cghidEventTap)
    Thread.sleep(forTimeInterval: 0.01)

    for modifierKeyCode in modifierKeyCodes.reversed() {
      let modifierUpEvent = CGEvent(
        keyboardEventSource: source,
        virtualKey: modifierKeyCode,
        keyDown: false
      )
      modifierUpEvent?.flags = flags(for: activeModifierKeyCodes)
      modifierUpEvent?.post(tap: .cghidEventTap)
      activeModifierKeyCodes.removeAll { $0 == modifierKeyCode }
    }
  }

  private func pressMediaKey(_ key: Int32) {
    postMediaKey(key, isDown: true)
    Thread.sleep(forTimeInterval: 0.02)
    postMediaKey(key, isDown: false)
  }

  private func openControlCenter() -> Bool {
    let script = """
    tell application "System Events"
      tell process "ControlCenter"
        repeat with theItem in every menu bar item of menu bar 1
          try
            set itemDescription to description of theItem
            if itemDescription is "Control Center" or itemDescription is "Control Centre" then
              click theItem
              return true
            end if
          end try
        end repeat
        return false
      end tell
    end tell
    """

    var error: NSDictionary?
    let appleScript = NSAppleScript(source: script)
    let result = appleScript?.executeAndReturnError(&error)
    if error != nil {
      return false
    }
    return result?.booleanValue ?? false
  }

  private func pressSystemEventsKeyCode(_ keyCode: Int, modifiers: [String]) -> Bool {
    let modifierClause: String
    if modifiers.isEmpty {
      modifierClause = ""
    } else if modifiers.count == 1 {
      modifierClause = " using \(modifiers[0])"
    } else {
      modifierClause = " using {\(modifiers.joined(separator: ", "))}"
    }

    let script = """
    tell application "System Events"
      key code \(keyCode)\(modifierClause)
      return true
    end tell
    """

    var error: NSDictionary?
    let appleScript = NSAppleScript(source: script)
    let result = appleScript?.executeAndReturnError(&error)
    if error != nil {
      return false
    }
    return result?.booleanValue ?? false
  }

  private func postMediaKey(_ key: Int32, isDown: Bool) {
    let state = isDown ? 0xA00 : 0xB00
    let flags = NSEvent.ModifierFlags(rawValue: UInt(state))
    let data1 = Int((key << 16) | Int32(state))

    let event = NSEvent.otherEvent(
      with: .systemDefined,
      location: .zero,
      modifierFlags: flags,
      timestamp: 0,
      windowNumber: 0,
      context: nil,
      subtype: 8,
      data1: data1,
      data2: -1
    )

    event?.cgEvent?.post(tap: .cghidEventTap)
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

class ControlKitStreamHandler: NSObject, FlutterStreamHandler {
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
