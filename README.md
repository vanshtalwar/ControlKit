# Commander

A powerful Flutter plugin for device accessibility control and automation. Commander provides rich, functional, and generic APIs, streams, and utilities that enable developers to implement accessibility controls and device automation features across multiple platforms.

## Platform Support

| Platform | Support Level | Implementation |
|----------|---------------|----------------|
| **Android** | ✅ Full | Accessibility Service with gesture simulation, key events, text input, node interaction |
| **macOS** | ✅ Full | CGEvent (Quartz) for mouse/keyboard injection, requires Accessibility permission |
| **Windows** | ✅ Full | SendInput API for mouse/keyboard injection |
| **Linux** | ✅ Full | XTest extension for mouse/keyboard injection |

---

## Features

### All Platforms

- **Touch/Mouse Gestures**: tap, double tap, long press, swipe, scroll, fling
- **Multi-touch Gestures**: pinch, zoom, two-finger swipe/tap (platform-dependent)
- **Drag Operations**: drag, drag and drop
- **Navigation Keys**: back, home, recents, notifications, quick settings
- **Text Input**: input text, paste, clear
- **Screen Info**: get screen dimensions and density

### Android Only

- **Node Interaction**: find and click UI elements by ID or text
- **Accessibility Tree**: access the full UI node hierarchy
- **Event Streams**: listen for service connection state changes
- **Multi-finger gestures**: three/four-finger swipes

---

## Installation

Add `commander` to your `pubspec.yaml`:

```yaml
dependencies:
  commander: ^0.1.0
```

Then run:

```bash
flutter pub get
```

---

# Platform Setup

## Android Setup

### 1. Understanding Android Accessibility Service

The Android Accessibility Service allows apps to assist users with disabilities by providing enhanced interaction capabilities. Commander uses this service to enable:

- **Gesture simulation**: Perform touch gestures programmatically
- **Global actions**: Trigger system navigation (back, home, recents)
- **UI tree access**: Read and interact with UI elements
- **Text input**: Input text into focused fields

> **⚠️ Important**: Accessibility services require explicit user consent. Users must manually enable the service in Settings > Accessibility.

### 2. Required Permissions

Add this permission to your app's `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
    
    <application ...>
        ...
    </application>
</manifest>
```

### 3. Automatic Configuration

Commander automatically includes the required accessibility service configuration. No manual AndroidManifest.xml modification is needed.

### 4. User Permission Flow

```dart
import 'package:commander/commander.dart';

final commander = Commander.instance;

if (!await commander.isPermissionGranted()) {
    await commander.openAccessibilitySettings();
}
```

### Android Best Practices

1. **Always check permission first**: Users must manually enable the service
2. **Handle service disconnections**: The service can be disabled at any time
3. **Use appropriate gesture durations**: 
   - Tap: 50-100ms
   - Swipe: 200-400ms
   - Long press: 500-1000ms
4. **Account for screen density**: Use `ScreenInfo` for dp/sp conversions
5. **Test on different devices**: Screen sizes and densities vary

#### Android Common Issues

| Issue | Solution |
|-------|----------|
| "Service not running" error | Guide user to enable service in Settings > Accessibility |
| Gesture cancelled | Another gesture interrupted; wait and retry |
| Node not found | UI may have changed; refresh accessibility tree |
| Text input fails | Ensure input field is focused first |

---

## macOS Setup

### 1. Understanding macOS Input Injection

macOS uses **Quartz Event Services** (`CGEvent`) for input injection. This is the system-level API that allows programmatic control of mouse and keyboard.

### 2. Required Permissions (CRITICAL)

macOS has strict security via **TCC (Transparency, Consent, and Control)**. Your app **will not work** without:

**Accessibility Permission:**
- System Settings → Privacy & Security → Accessibility
- Your app must be added to the allowed apps list

### 3. Entitlements

Add to your `macos/Runner/DebugProfile.entitlements` and `Release.entitlements`:

```xml
<key>com.apple.security.app-sandbox</key>
<false/>
<key>com.apple.security.device.input-monitoring</key>
<true/>
```

Or if not using sandbox:
```xml
<key>com.apple.security.app-sandbox</key>
<false/>
```

### 4. Check Permission in Code

```dart
final commander = Commander.instance;

if (!await commander.isPermissionGranted()) {
    // Opens System Settings → Privacy & Security → Accessibility
    await commander.openAccessibilitySettings();
}
```

### 5. Coordinate System

**Important**: macOS uses a **bottom-left origin** coordinate system. Commander automatically converts coordinates internally, so you can use top-left origin (same as Flutter) when calling APIs.

```
Flutter/Commander: (0,0) = top-left
macOS Native:      (0,0) = bottom-left
```

### macOS Key Codes

macOS uses hardware key codes, not characters:

| Key | Code |
|-----|------|
| Return | 36 |
| Tab | 48 |
| Space | 49 |
| Delete | 51 |
| Escape | 53 |
| A-Z | 0-25 |
| 0-9 | 29, 18-23, 26-28 |

### macOS Limitations

- Multi-finger gestures are simulated but may not work identically to trackpad
- Node interaction (accessibility tree) is not available
- `pressHome`, `pressNotifications`, `pressQuickSettings`, `pressPowerDialog` are not available

---

## Windows Setup

### 1. Understanding Windows Input Injection

Windows uses the **SendInput API** for input injection. This is the modern, reliable method for both mouse and keyboard simulation.

### 2. No Special Permissions Required

Unlike macOS/Android, Windows does not require special permissions for input injection in most cases.

### 3. UAC and Elevated Apps

Input injection may be **blocked** when:
- Target app is running as Administrator (UAC elevated)
- Windows is on the Secure Desktop (login screen, UAC prompt)

**Solution**: Run your app as Administrator if you need to control elevated apps.

### 4. Coordinate System

Windows uses **absolute coordinates** scaled to 0-65535 range internally. Commander handles this conversion automatically.

### 5. Multi-Monitor Support

Commander works with multi-monitor setups. Coordinates are relative to the primary monitor's top-left corner.

### Windows Key Codes

| Key | Virtual Key Code |
|-----|-----------------|
| Back | 0x08 |
| Tab | 0x09 |
| Return | 0x0D |
| Shift | 0x10 |
| Control | 0x11 |
| Alt | 0x12 |
| Escape | 0x1B |
| Space | 0x20 |
| Left | 0x25 |
| Up | 0x26 |
| Right | 0x27 |
| Down | 0x28 |
| A-Z | 0x41-0x5A |
| 0-9 | 0x30-0x39 |

### Windows Limitations

- Multi-finger gestures are not supported
- Node interaction is not available
- `pressHome` opens Start Menu (simulates Win key)
- `pressRecents` opens Task View (Win+Tab)

---

## Linux Setup

### 1. Understanding Linux Input Injection

Linux uses the **XTest extension** (part of X11) for input injection. This is the standard method for simulating mouse and keyboard input on X11-based systems.

### 2. Dependencies

Ensure X11 development libraries are installed:

```bash
# Ubuntu/Debian
sudo apt-get install libx11-dev libxtst-dev

# Fedora
sudo dnf install libX11-devel libXtst-devel

# Arch Linux
sudo pacman -S libx11 libxtst
```

### 3. Wayland Note

Commander currently supports **X11 only**. On Wayland systems:
- XWayland apps can be controlled
- Native Wayland apps cannot be controlled via XTest

### 4. No Special Permissions Required

XTest extension works without special permissions for the user's own session.

### Linux Limitations

- Multi-finger gestures are not supported
- Node interaction is not available
- `pressHome` is not available
- `pressNotifications`, `pressQuickSettings`, `pressPowerDialog` are not available
- Volume keys depend on desktop environment

---

# Usage

## Basic Setup

```dart
import 'package:commander/commander.dart';

final commander = Commander.instance;

// Check platform support
if (commander.isSupported) {
    print('Commander is supported');
}

// Listen for service connection changes
commander.setConnectionCallback((connected) {
    print('Service ${connected ? "connected" : "disconnected"}');
});
```

## Permission Management

```dart
// Check if permission is granted
final hasPermission = await commander.isPermissionGranted();

// Request permission (opens settings)
if (!hasPermission) {
    await commander.openAccessibilitySettings();
}

// Check if service is running (Android only)
final isRunning = await commander.isServiceRunning();
```

## Screen Information

```dart
final screenInfo = await commander.getScreenSize();
if (screenInfo != null) {
    print('Screen: ${screenInfo.width}x${screenInfo.height}');
    print('Density: ${screenInfo.density}');
    
    // Convert units
    final pixels = screenInfo.dpToPx(16);
    final textPixels = screenInfo.spToPx(14);
}
```

## Touch/Mouse Gestures

```dart
// Tap/Click
await commander.tap(500, 1000);
await commander.doubleTap(500, 1000);
await commander.longPress(500, 1000, duration: 1000);

// Swipe/Drag
await commander.swipe(100, 500, 100, 100);
await commander.swipeUp(distance: 500);
await commander.swipeDown(distance: 500);
await commander.swipeLeft(distance: 500);
await commander.swipeRight(distance: 500);

// Scroll (slower, more controlled)
await commander.scrollUp(distance: 500, duration: 500);

// Fling (fast swipe)
await commander.fling(100, 1000, 100, 200);

// Drag and drop
await commander.dragAndDrop(100, 500, 400, 500);
```

## Multi-Touch Gestures

```dart
// Pinch and zoom (Android primarily)
await commander.pinch(500, 1000, distance: 200);
await commander.zoom(500, 1000, distance: 200);

// Two-finger gestures
await commander.twoFingerSwipe(100, 500, 100, 100);
await commander.twoFingerTap(500, 1000);

// Multi-finger swipes (Android 8+)
await commander.threeFingerSwipe(direction: 'up');
await commander.fourFingerSwipe(direction: 'down');
```

## Navigation Keys

```dart
// System navigation
await commander.pressBack();
await commander.pressHome();
await commander.pressRecents();

// System UI
await commander.pressNotifications();
await commander.pressQuickSettings();
await commander.pressPowerDialog();

// Volume controls
await commander.pressVolumeUp();
await commander.pressVolumeDown();
```

## Text Input

```dart
// Input text
await commander.inputText('Hello, World!');

// Paste from clipboard
await commander.pasteText();

// Clear focused text field
await commander.clearText();
```

## Node Interaction (Android Only)

```dart
// Get accessibility tree
final rootNode = await commander.getRootInActiveWindow();

// Click by ID or text
await commander.clickNodeById('com.example.app:id/button');
await commander.clickNodeByText('Sign In');

// Find nodes
final nodes = await commander.findNodesByText('Settings');
for (final node in nodes) {
    print('Found: ${node.text} at ${node.bounds}');
}
```

## Handling Results

```dart
final result = await commander.tap(500, 1000);

switch (result) {
    case GestureResult.success:
        print('Success');
        break;
    case GestureResult.serviceNotRunning:
        print('Service not running (Android)');
        break;
    case GestureResult.permissionNotGranted:
        print('Permission not granted');
        break;
    case GestureResult.platformNotSupported:
        print('Not supported on this platform');
        break;
    case GestureResult.unknownError:
        print('Unknown error');
        break;
    case GestureResult.cancelled:
        print('Cancelled');
        break;
}
```

---

# API Reference

## Commander Class

| Property/Method | Description | Returns |
|----------------|-------------|---------|
| `instance` | Singleton instance | `Commander` |
| `isSupported` | Check platform support | `bool` |
| `isMacOS` | Running on macOS | `bool` |
| `isWindows` | Running on Windows | `bool` |
| `isLinux` | Running on Linux | `bool` |
| `isDesktop` | Running on desktop | `bool` |
| `isPermissionGranted()` | Check permission | `Future<bool>` |
| `isServiceRunning()` | Check if service active | `Future<bool>` |
| `requestPermission()` | Request permission | `Future<bool>` |
| `openAccessibilitySettings()` | Open settings | `Future<bool>` |
| `getScreenSize()` | Get screen dimensions | `Future<ScreenInfo?>` |
| `setConnectionCallback()` | Set connection listener | `void` |
| `connectionStream` | Stream of connection events | `Stream<bool>` |
| `dispose()` | Release resources | `void` |

## Gesture Methods

All gesture methods return `Future<GestureResult>`.

| Method | Parameters |
|--------|------------|
| `tap(x, y, duration)` | Coordinates, optional duration |
| `doubleTap(x, y, delay)` | Coordinates, optional delay |
| `longPress(x, y, duration)` | Coordinates, optional duration |
| `swipe(startX, startY, endX, endY, duration)` | Start/end coordinates |
| `swipeUp/down/left/right(distance, duration)` | Optional distance/duration |
| `scroll(...)` | Same as swipe, longer duration |
| `fling(...)` | Same as swipe, shorter duration |
| `pinch(centerX, centerY, distance, duration)` | Center point, distance |
| `zoom(centerX, centerY, distance, duration)` | Center point, distance |
| `twoFingerSwipe(...)` | Start/end + spacing |
| `twoFingerTap(x, y, spacing, duration)` | Coordinates + spacing |
| `threeFingerSwipe(direction, ...)` | Direction (up/down) |
| `fourFingerSwipe(direction, ...)` | Direction (up/down) |
| `drag(startX, startY, endX, endY, duration)` | Start/end coordinates |
| `dragAndDrop(...)` | With hold duration |

## Navigation Methods

| Method | Description |
|--------|-------------|
| `pressBack()` | Back navigation |
| `pressHome()` | Home screen |
| `pressRecents()` | Task switcher |
| `pressNotifications()` | Notification panel |
| `pressQuickSettings()` | Quick settings |
| `pressPowerDialog()` | Power menu |
| `pressEnter()` | Enter key |
| `pressTab()` | Tab key |
| `pressEscape()` | Escape key |
| `pressDelete()` | Delete/Backspace |
| `pressVolumeUp()` | Volume up |
| `pressVolumeDown()` | Volume down |

---

# Security & Privacy

## Android

Accessibility services are powerful. Please note:
- **User Consent Required**: Users must explicitly enable the service
- **Transparent Purpose**: Clearly explain why your app needs accessibility access
- **Data Handling**: The service can access UI content - handle responsibly
- **Google Play Policy**: Apps using accessibility services must comply with Google Play policies

## macOS

- **Accessibility Permission Required**: Apps must be granted Accessibility access
- **App Store Restrictions**: Remote control apps may face App Store review challenges
- **Sandbox Limitations**: Sandbox restrictions may prevent input injection

## Windows

- **UAC Limitations**: Cannot inject input to elevated apps without running elevated
- **Secure Desktop**: Input injection blocked on secure desktop screens

## Linux

- **X11 Only**: Currently supports X11/XWayland only
- **Session Scope**: Input injection limited to the user's own session

---

# Example App

See the `example/` directory for a complete test application.

```bash
cd example
flutter run
```

---

## License

MIT License
