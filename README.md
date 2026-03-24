# ControlKit

[![controlkit](https://img.shields.io/badge/powered_by-JanuScaler-b?style=for-the-badge&logo=Januscaler&logoColor=%238884ED&label=Powered%20By&labelColor=white&color=%238884ED)](https://januscaler.com)  

[![pub package](https://img.shields.io/pub/v/controlkit.svg)](https://pub.dev/packages/controlkit)[![Gitter](https://badges.gitter.im/flutter_controlkit/Lobby.svg)](https://gitter.im/flutter_controlkit/Lobby?utm_source=badge&utm_medium=badge&utm_campaign=pr-badge)
<img src="images/controlkit.jpg" alt="ControlKit" width="100%" style="object-fit:contain"/>

ControlKit is a Flutter plugin for automation-style input control across Android and desktop platforms. It exposes a single Dart API for:

- pointer gestures such as tap, swipe, drag, fling, and scroll
- keyboard and system navigation actions
- desktop workspace switching and media controls
- Android accessibility tree lookup and node interaction
- screen information and platform capability checks

This README is intentionally detailed. It describes what each API does, how the current implementation works on each platform, when an API will not work, and what behavior you should expect before shipping it in a real app.

## What ControlKit Is

ControlKit is useful when your app needs to:

- automate testing or internal tools on device or desktop
- trigger system-level navigation or shortcut flows
- simulate pointer or keyboard interactions
- build accessibility-assistive utilities
- inspect and interact with Android accessibility nodes

ControlKit is not a guaranteed cross-platform abstraction for every OS shell feature. Some APIs map cleanly across platforms, while others intentionally map to the nearest platform-specific behavior.

## Development
controlkit is mostly written using advanced LLM prompting techniques, with some manual code review and testing. The project is a proof of concept for how LLMs can be used to generate complex cross-platform code with a single shared API surface.

## Platform Support

| Platform | Status | Implementation | Notes |
|----------|--------|----------------|-------|
| `Android` | Strongest support | Accessibility Service | Full gesture + node APIs, permission required |
| `macOS` | Broad desktop support | Quartz `CGEvent` + `System Events` UI scripting | Accessibility permission required, some system actions depend on user shortcut settings |
| `Windows` | Broad desktop support | `SendInput` + monitor APIs | Some shell actions are shortcut-based |
| `Linux` | Broad desktop support on X11 | X11 + XTest | X11/XWayland only, desktop-environment-dependent shell actions |
| `iOS` | Not supported | N/A | `isSupported == false` |

## Feature Overview

### Shared APIs

- `tap`, `doubleTap`, `longPress`
- `swipe`, `swipeUp`, `swipeDown`, `swipeLeft`, `swipeRight`
- `scroll`, `scrollUp`, `scrollDown`, `scrollLeft`, `scrollRight`
- `fling`, `drag`, `dragAndDrop`
- `pressBack`, `pressHome`, `pressRecents`
- `pressNotifications`, `pressQuickSettings`, `pressPowerDialog`
- `pressEnter`, `pressTab`, `pressEscape`, `pressDelete`
- `pressVolumeUp`, `pressVolumeDown`
- `getScreenSize`
- `inputText`, `pasteText`, `clearText`
- service/permission helpers

### Desktop-focused APIs

- `pressBrightnessUp`, `pressBrightnessDown`
- `showWorkspaces`
- `switchWorkspaceLeft`
- `switchWorkspaceRight`
- desktop wheel / touchpad-style scrolling

### Android-only APIs

- `getRootInActiveWindow`
- `clickNodeById`
- `clickNodeByText`
- `findNodesByText`
- `findNodesById`
- the most meaningful implementations of `pinch`, `zoom`, `twoFingerSwipe`, `twoFingerTap`, `threeFingerSwipe`, and `fourFingerSwipe`

---

## Installation

Add ControlKit to `pubspec.yaml`:

```yaml
dependencies:
  controlkit: ^0.1.0
```

Then install packages:

```bash
flutter pub get
```

Import it:

```dart
import 'package:controlkit/controlkit.dart';
```

---

## Quick Start

The primary API is exposed through the `ControlKit` singleton:

```dart
final controlkit = ControlKit.instance;
```

Typical startup flow:

```dart
final controlkit = ControlKit.instance;

if (!controlkit.isSupported) {
  print('ControlKit is not supported on this platform');
  return;
}

if (!await controlkit.isPermissionGranted()) {
  await controlkit.requestPermission();
}

final info = await controlkit.getScreenSize();
print('Screen info: ${info?.width} x ${info?.height}');
```

---

## Mental Model

ControlKit does not implement every method the same way on every OS.

- On Android, many methods map to Accessibility Service gestures or global actions.
- On macOS, pointer and key injection mostly use Quartz events, while some shell features such as Control Center or workspace shortcuts use `System Events` UI scripting or keyboard shortcuts.
- On Windows, ControlKit uses `SendInput` for pointer and keyboard events and monitor APIs for brightness where available.
- On Linux, ControlKit uses X11/XTest. Shell-level actions vary more by desktop environment than on other platforms.

If you call an API that is not supported on the current platform, ControlKit returns `GestureResult.platformNotSupported`.

---

## Result Semantics

Most interactive APIs return `Future<GestureResult>`.

| Result | Meaning |
|--------|---------|
| `GestureResult.success` | The platform backend accepted the request |
| `GestureResult.cancelled` | Gesture was interrupted or cancelled |
| `GestureResult.serviceNotRunning` | Android accessibility service is not active |
| `GestureResult.permissionNotGranted` | Required accessibility/input permission is missing |
| `GestureResult.platformNotSupported` | The API is unsupported on the current platform |
| `GestureResult.unknownError` | Platform code returned an unexpected failure |

Important: `success` means the native layer accepted the request. It does not guarantee the target application or shell reacted exactly the way you expected. Shell shortcuts, focus state, desktop environment, and OS settings still matter.

## Real-time Events and Acknowledgements

ControlKit currently has two different kinds of feedback:

1. Immediate method acknowledgement through the returned `Future<GestureResult>`
2. A lightweight connection/service event stream through `connectionStream` and `setConnectionCallback()`

What ControlKit does **not** currently provide is a real-time per-action event stream such as:

- "tap completed"
- "scroll was applied by the target app"
- "workspace switch succeeded"
- "Control Center opened"
- "target UI changed after the event"

That means:

- `GestureResult.success` only tells you that the native layer accepted the request
- it does not mean the operating system visually changed state
- it does not mean the target application received focus or responded as expected
- it does not provide post-action telemetry from the platform

Today, if you need to know whether something really happened after an action, you must verify it at a higher layer, for example by:

- checking your own app state
- reading Android accessibility nodes again
- observing screen/UI changes in your own app
- combining ControlKit with app-specific assertions or external automation checks

Current event support:

- `connectionStream`: emits service/connection-style availability events
- `setConnectionCallback()`: convenience wrapper around the event stream

Current non-support:

- no per-gesture completion event stream
- no per-key-event callback stream
- no desktop shell-state change stream
- no built-in "action receipt" object beyond `GestureResult`

---

## Platform Setup

## Android

### How it works

ControlKit uses an Android Accessibility Service to:

- dispatch gestures
- perform global actions such as Back/Home/Recents
- inspect the accessibility node tree
- click or query nodes by text or ID

### What is required

- the user must explicitly enable the accessibility service
- you should guide the user to Accessibility settings if permission is not granted

Example:

```dart
final controlkit = ControlKit.instance;

if (!await controlkit.isPermissionGranted()) {
  await controlkit.openAccessibilitySettings();
}
```

### Recommended manifest permission

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
</manifest>
```

### Overriding the Accessibility strings shown in Settings

The Android Accessibility settings UI displays the service label and description from the plugin's string resources.

If you want those strings to match your app's product name or a more user-friendly explanation, define these resources in your app module and Android resource merging will override the plugin defaults:

```xml
<resources>
    <string name="controlkit_accessibility_service_label">My App Accessibility Service</string>
    <string name="controlkit_accessibility_service_description">
        Allows My App to automate gestures, navigation, and text input after you enable accessibility access.
    </string>
</resources>
```

Add them to your app's `android/app/src/main/res/values/strings.xml`.

### Best practices

1. Always check `isPermissionGranted()` before interactive actions.
2. If you use node APIs, expect UI layout changes to break selectors over time.
3. Prefer text entry only when the target field is focused.
4. Test on different Android versions because gesture and global-action behavior can vary.

### Where Android APIs may fail

- service disabled by user
- target UI changed
- another gesture or overlay interrupted the accessibility gesture
- device policy or OEM customization blocks certain global actions

## macOS

### How it works

ControlKit uses a mix of:

- Quartz `CGEvent` for pointer and keyboard injection
- `System Events` UI scripting for some shell-level actions such as:
  - `pressQuickSettings()` opening Control Center
  - workspace-related shortcuts such as `showWorkspaces()` and `threeFingerSwipe(...)`

### What is required

macOS will not allow ControlKit to work correctly without Accessibility permission:

- System Settings -> Privacy & Security -> Accessibility
- add the host app and enable it

If your macOS app is sandboxed, you may also need appropriate entitlements depending on your setup.

### Coordinate system

ControlKit expects Flutter-style top-left coordinates. The plugin converts them internally for macOS.

```text
Flutter / ControlKit: (0, 0) = top-left
macOS native APIs:   (0, 0) = bottom-left
```

### macOS behavior notes

- `pressBack()` maps to `Command + [`
- `pressRecents()` maps to `Command + Tab`
- `pressQuickSettings()` opens macOS Control Center via UI scripting
- `showWorkspaces()` and workspace switching use control-arrow style shortcuts through `System Events`
- `threeFingerSwipe(up/down/left/right)` on macOS is implemented as a shell shortcut mapping, not true low-level trackpad finger synthesis

### macOS limitations

- `pressHome()` is not supported
- `pressNotifications()` is not supported
- `pressPowerDialog()` is not supported
- node APIs are not supported
- multi-touch APIs do not behave like true hardware touchpad gestures
- Mission Control and workspace APIs depend on the user's current macOS keyboard shortcut settings
- Control Center opening depends on the menu bar item being exposed to Accessibility/UI scripting

## Windows

### How it works

ControlKit uses:

- `SendInput` for mouse and keyboard injection
- monitor brightness APIs for brightness control where the display supports them

### What is required

No special permission is usually needed for normal desktop apps. However:

- elevated/UAC apps may ignore normal input injection
- secure desktop surfaces such as UAC prompts are not controllable

### Windows behavior notes

- `pressHome()` maps to the Start key
- `pressRecents()` maps to `Win + Tab`
- `pressNotifications()` maps to `Win + N`
- `pressQuickSettings()` maps to `Win + A`
- `threeFingerSwipe(up/down)` maps to Task View-style behavior
- `threeFingerSwipe(left/right)` maps to `Ctrl + Win + Left/Right`
- `scroll()` and directional scroll helpers use real vertical or horizontal wheel events

### Windows limitations

- multi-touch APIs are not true multi-touch
- node APIs are not supported
- `pressPowerDialog()` is intentionally unsupported to avoid unsafe desktop behavior
- brightness control only works when the monitor stack exposes supported brightness controls

## Linux

### How it works

ControlKit uses:

- X11 display access
- XTest for synthetic mouse and keyboard input

### What is required

Linux desktop support currently means X11 or XWayland.

Install the X11 development libraries when building locally:

```bash
# Ubuntu / Debian
sudo apt-get install libx11-dev libxtst-dev

# Fedora
sudo dnf install libX11-devel libXtst-devel

# Arch
sudo pacman -S libx11 libxtst
```

### Linux behavior notes

- `pressBack()` maps to `Alt + Left`
- `pressHome()` maps to the Super key / launcher
- `pressRecents()` maps to `Alt + Tab`
- `threeFingerSwipe(left/right)` maps to `Ctrl + Alt + Left/Right`
- `threeFingerSwipe(up/down)` maps to the Super key behavior of the current desktop environment
- scroll helpers use wheel-button emulation (`4/5/6/7`) on X11

### Linux limitations

- Wayland-native applications are not supported through XTest
- node APIs are not supported
- `pressNotifications()`, `pressQuickSettings()`, and `pressPowerDialog()` are intentionally unsupported as generic Linux shell actions
- volume and brightness keys depend on the active desktop environment and current key bindings

---

## Core Usage Patterns

## Basic lifecycle

```dart
final controlkit = ControlKit.instance;

controlkit.setConnectionCallback((connected) {
  print('ControlKit connection: $connected');
});

// ... use controlkit ...

controlkit.dispose();
```

### `connectionStream` and `setConnectionCallback()`

These APIs are mainly useful on Android where service state is meaningful. Desktop platforms currently emit a connected-style event when the event stream is listened to, but desktop "service" semantics are much lighter than Android accessibility service lifecycle.

These APIs are not action telemetry APIs. They do not tell you whether `tap()`, `pressRecents()`, `showWorkspaces()`, or any other action actually caused a visible platform change.

### `isServiceRunning()`

- Android: meaningful, checks accessibility service availability
- macOS / Windows: effectively always available when plugin is loaded
- Linux: true when an X display is available

Use it as an Android readiness check first, and as a light capability signal on desktop.

## Permission flow

```dart
final granted = await controlkit.isPermissionGranted();

if (!granted) {
  final opened = await controlkit.requestPermission();
  print('Settings opened: $opened');
}
```

Behavior:

- Android: checks accessibility service permission state
- macOS: checks Accessibility trust state
- Windows: generally returns true
- Linux: currently reflects X display availability more than a true permission model

## Screen information

```dart
final info = await controlkit.getScreenSize();

if (info != null) {
  print(info.width);
  print(info.height);
  print(info.density);
}
```

`ScreenInfo` is useful for:

- picking gesture coordinates
- converting dp/sp style units
- centering demo actions on the screen

---

## Gesture APIs

## Single-point actions

### `tap(x, y, {duration})`

Performs a simple click/tap at a screen coordinate.

Use when:

- activating a button or control at a known screen location
- simulating a simple desktop click
- driving a predictable Android UI element by coordinates

### `doubleTap(x, y, {delay})`

Performs two taps/clicks in sequence.

Use when:

- opening desktop files/items
- triggering double-tap behavior in custom UIs

### `longPress(x, y, {duration})`

Holds the pointer at a location before releasing.

Use when:

- opening context actions
- simulating press-and-hold interaction

## Motion gestures

### `swipe(startX, startY, endX, endY, {duration})`

Performs a drag-like directional motion between two points.

On desktop this is pointer movement with button hold semantics. On Android it maps to accessibility gesture dispatch.

### `swipeUp/down/left/right({distance, duration, startX/startY})`

Convenience wrappers around directional swipe motions.

Use when:

- you want directional behavior without computing coordinates manually
- you want a quick gesture based on screen center or an inferred start point

### `fling(startX, startY, endX, endY, {duration})`

A faster motion than `swipe()`. Good for momentum-style interactions.

### `drag(startX, startY, endX, endY, {duration})`

Explicit drag motion with the pointer held down.

### `dragAndDrop(startX, startY, endX, endY, {holdDuration, dragDuration})`

For APIs that conceptually represent pick-up and move behavior.

Note: the current desktop implementations are focused on practical drag behavior. `holdDuration` exists in the Dart API, but do not assume every native implementation uses it as a distinct pre-drag pause.

## Scroll APIs

### `scroll(startX, startY, endX, endY, {duration})`

Represents scrolling intent rather than drag intent.

Current platform behavior:

- Android: handled through gesture-style movement
- macOS: emits wheel-style scroll events
- Windows: emits vertical or horizontal wheel events
- Linux: emits X11 wheel/button scroll events

This means `scroll()` on desktop is better for:

- wheel scrolling a list
- trackpad-like two-finger vertical or horizontal movement
- horizontal scrollers or carousels

### `scrollUp/down/left/right({distance, duration, startX/startY})`

Directional convenience wrappers for `scroll()`.

These are often the best desktop-friendly "mouse wheel" or "touchpad scroll" entry points.

## Multi-touch APIs

### `pinch(centerX, centerY, {distance, duration})`
### `zoom(centerX, centerY, {distance, duration})`
### `twoFingerSwipe(...)`
### `twoFingerTap(...)`
### `threeFingerSwipe(...)`
### `fourFingerSwipe(...)`

These methods exist across the shared Dart API, but support is highly platform-specific.

Practical meaning by platform:

- Android: strongest support, especially for accessibility gesture semantics
- macOS: `threeFingerSwipe()` is mapped to workspace/app-overview shortcuts, not true low-level trackpad finger injection
- Windows: `threeFingerSwipe()` is a shell shortcut mapping, not physical touchpad synthesis
- Linux: `threeFingerSwipe()` maps to shell shortcuts; other multi-touch APIs are mostly placeholders

Recommended guidance:

- if you need real Android multi-finger accessibility behavior, use these APIs on Android
- if you need workspace switching on desktop, use `threeFingerSwipe()` or the explicit workspace APIs
- do not rely on `pinch`, `zoom`, or `twoFingerTap` as true hardware multi-touch outside Android

Examples:

```dart
await controlkit.pinch(500, 900, distance: 200);
await controlkit.zoom(500, 900, distance: 200);
await controlkit.twoFingerSwipe(100, 500, 100, 100);
await controlkit.twoFingerTap(500, 1000);

await controlkit.threeFingerSwipe(direction: 'up');
await controlkit.threeFingerSwipe(direction: 'left');
await controlkit.threeFingerSwipe(direction: 'right');
await controlkit.fourFingerSwipe(direction: 'down');
```

---

## Navigation and Keyboard APIs

## Navigation actions

### `pressBack()`

Meaning by platform:

- Android: global Back action
- macOS: `Command + [`
- Linux: `Alt + Left`
- Windows: browser back virtual key

### `pressHome()`

Meaning by platform:

- Android: global Home action
- Linux: Super / launcher
- Windows: Start menu
- macOS: unsupported

### `pressRecents()`

Meaning by platform:

- Android: recents overview
- macOS: `Command + Tab`
- Linux: `Alt + Tab`
- Windows: `Win + Tab`

### `pressNotifications()`

Meaning by platform:

- Android: notification shade
- Windows: `Win + N`
- macOS: unsupported
- Linux: unsupported as a generic shell action

### `pressQuickSettings()`

Meaning by platform:

- Android: quick settings panel
- Windows: `Win + A`
- macOS: opens Control Center through UI scripting
- Linux: unsupported as a generic shell action

### `pressPowerDialog()`

Meaning by platform:

- Android: system power dialog
- desktop: intentionally unsupported on macOS/Linux, and unsupported on Windows for safety

## Keyboard actions

### `pressEnter()`
### `pressTab()`
### `pressEscape()`
### `pressDelete()`

These are straightforward key injection helpers.

Use them for:

- dialog confirmation / dismissal
- focus traversal
- deleting text or focused items
- simple keyboard-driven UI flows

## Media and workspace actions

### `pressVolumeUp()` / `pressVolumeDown()`

Meaning by platform:

- Android: volume key events
- macOS: media key events
- Windows: volume virtual key events
- Linux: XF86 audio keys

These may still depend on shell or device policy behavior.

### `pressBrightnessUp()` / `pressBrightnessDown()`

Desktop-only helpers.

Meaning by platform:

- macOS: media brightness keys
- Windows: monitor brightness APIs when supported
- Linux: XF86 brightness keys
- Android: unsupported through this API

### `showWorkspaces()`
### `switchWorkspaceLeft()`
### `switchWorkspaceRight()`

Desktop-only helpers.

Meaning by platform:

- macOS: Mission Control / control-arrow style workspace shortcuts via `System Events`
- Windows: Task View or `Ctrl + Win + Left/Right`
- Linux: Super or `Ctrl + Alt + Left/Right` depending on the action

Use these when you want a clearer intent than `threeFingerSwipe()`.

Examples:

```dart
await controlkit.showWorkspaces();
await controlkit.switchWorkspaceLeft();
await controlkit.switchWorkspaceRight();
```

---

## Text Input APIs

### `inputText(text)`

Injects text characters into the currently focused field.

Expectations:

- target field should already be focused
- special characters may behave differently across platforms depending on input method and keyboard layout
- desktop implementations simulate keyboard text entry rather than clipboard paste

### `pasteText()`

Uses the current platform paste shortcut:

- macOS: `Command + V`
- Windows/Linux: `Ctrl + V`
- Android: platform key-event based action

Requires the clipboard to already contain the desired text and the target field to be focused.

### `clearText()`

Clears the focused field using a select-all + delete style flow where applicable.

Typical behavior:

- macOS: `Command + A`, then delete
- Windows/Linux: `Ctrl + A`, then backspace/delete style behavior

Example:

```dart
await controlkit.inputText('Hello from ControlKit');
await controlkit.pasteText();
await controlkit.clearText();
```

---

## Android Accessibility Node APIs

These APIs are Android-only. On other platforms they return neutral values such as `null` or empty lists.

### `getRootInActiveWindow()`

Returns the root accessibility node for the active window.

Use when:

- exploring current UI structure
- debugging node hierarchy
- building custom Android automation logic

### `clickNodeById(id)`
### `clickNodeByText(text)`

Convenience actions that ask the Android accessibility layer to locate and activate a node.

### `findNodesByText(text)`
### `findNodesById(id)`

Return matching nodes so you can inspect them before acting.

Example:

```dart
final root = await controlkit.getRootInActiveWindow();
print(root?.className);

await controlkit.clickNodeByText('Sign in');

final nodes = await controlkit.findNodesById('com.example:id/login');
for (final node in nodes) {
  print(node.text);
}
```

Where these may fail:

- the app UI changed
- target text is localized differently
- the app is not exposing useful accessibility metadata

---

## Full API Reference

## ControlKit instance and state

| API | Return type | What it means |
|-----|-------------|---------------|
| `ControlKit.instance` | `ControlKit` | Singleton entry point |
| `isSupported` | `bool` | True on Android, macOS, Windows, Linux |
| `isAndroid` | `bool` | Convenience platform check |
| `isMacOS` | `bool` | Convenience platform check |
| `isWindows` | `bool` | Convenience platform check |
| `isLinux` | `bool` | Convenience platform check |
| `isDesktop` | `bool` | True on macOS, Windows, Linux |
| `connectionStream` | `Stream<bool>` | Broadcast connection/service availability stream, not per-action feedback |
| `setConnectionCallback()` | `void` | Convenience listener for connection/service availability, not action completion |
| `dispose()` | `void` | Cancel internal stream subscription |

## Permission and service APIs

| API | Return type | Notes |
|-----|-------------|-------|
| `isPermissionGranted()` | `Future<bool>` | Checks current permission/readiness |
| `requestPermission()` | `Future<bool>` | Opens settings if needed |
| `openAccessibilitySettings()` | `Future<bool>` | Opens OS accessibility/settings flow |
| `isServiceRunning()` | `Future<bool>` | Most meaningful on Android |

## Screen and node APIs

| API | Return type | Notes |
|-----|-------------|-------|
| `getScreenSize()` | `Future<ScreenInfo?>` | Width, height, density information |
| `getRootInActiveWindow()` | `Future<AccessibilityNodeInfo?>` | Android only |
| `clickNodeById()` | `Future<GestureResult>` | Android only |
| `clickNodeByText()` | `Future<GestureResult>` | Android only |
| `findNodesByText()` | `Future<List<AccessibilityNodeInfo>>` | Android only |
| `findNodesById()` | `Future<List<AccessibilityNodeInfo>>` | Android only |

## Gesture APIs

| API | Notes |
|-----|-------|
| `tap(x, y, duration)` | Single pointer press |
| `doubleTap(x, y, delay)` | Two taps in sequence |
| `longPress(x, y, duration)` | Hold before release |
| `swipe(startX, startY, endX, endY, duration)` | Drag-like motion |
| `swipeUp/down/left/right(...)` | Directional helpers |
| `scroll(startX, startY, endX, endY, duration)` | Scroll intent; desktop uses wheel-style events |
| `scrollUp/down/left/right(...)` | Directional scroll helpers |
| `fling(...)` | Fast swipe |
| `drag(...)` | Explicit drag |
| `dragAndDrop(...)` | Drag and release |
| `pinch(...)` | Best on Android |
| `zoom(...)` | Best on Android |
| `twoFingerSwipe(...)` | Best on Android |
| `twoFingerTap(...)` | Best on Android |
| `threeFingerSwipe(direction, ...)` | Android multi-finger or desktop workspace mapping |
| `fourFingerSwipe(direction, ...)` | Mostly useful on Android |

## Navigation, key, media, and workspace APIs

| API | Notes |
|-----|-------|
| `pressBack()` | Platform-specific back behavior |
| `pressHome()` | Home/launcher behavior where supported |
| `pressRecents()` | Task/app switcher |
| `pressNotifications()` | Notification panel / center where supported |
| `pressQuickSettings()` | Quick settings / Control Center where supported |
| `pressPowerDialog()` | Android-only in practice |
| `pressEnter()` | Enter/Return |
| `pressTab()` | Tab |
| `pressEscape()` | Escape |
| `pressDelete()` | Delete/backspace style behavior |
| `pressVolumeUp()` | Volume up |
| `pressVolumeDown()` | Volume down |
| `pressBrightnessUp()` | Desktop-only brightness up |
| `pressBrightnessDown()` | Desktop-only brightness down |
| `showWorkspaces()` | Desktop workspace/task overview |
| `switchWorkspaceLeft()` | Desktop workspace left |
| `switchWorkspaceRight()` | Desktop workspace right |

## Text APIs

| API | Notes |
|-----|-------|
| `inputText(text)` | Injects text into focused field |
| `pasteText()` | Uses platform paste shortcut |
| `clearText()` | Uses select-all + delete style behavior |

---

## Recipes

## Focus a field and type

```dart
await controlkit.tap(400, 320);
await controlkit.clearText();
await controlkit.inputText('admin@example.com');
```

## Scroll a desktop list

```dart
await controlkit.scrollUp(distance: 500, duration: 400);
await controlkit.scrollDown(distance: 300, duration: 300);
```

## Open desktop workspace overview

```dart
await controlkit.showWorkspaces();
```

## Switch workspaces

```dart
await controlkit.switchWorkspaceLeft();
await controlkit.switchWorkspaceRight();
```

## Use three-finger desktop mapping

```dart
await controlkit.threeFingerSwipe(direction: 'up');
await controlkit.threeFingerSwipe(direction: 'left');
await controlkit.threeFingerSwipe(direction: 'right');
```

## Handle results defensively

```dart
final result = await controlkit.pressQuickSettings();

switch (result) {
  case GestureResult.success:
    print('Opened successfully');
    break;
  case GestureResult.platformNotSupported:
    print('This platform does not support the action');
    break;
  default:
    print('Action failed: $result');
}
```

---

## Example App

The `example/` app is designed as a guided API tour for ControlKit rather than a minimal sample.

Run it:

```bash
cd example
flutter run
```

The example includes:

- permission and readiness checks
- screen info and coordinate presets
- gesture, swipe, drag, and scroll demos
- desktop wheel/touchpad-style scroll demos
- Android multi-touch demos
- desktop workspace switching demos
- navigation and keyboard recipes
- text entry demos
- Android node tree inspection demos

This app is the best place to understand how the current platform actually maps ControlKit methods.

---

## Security and Privacy

ControlKit is powerful. Treat it like an automation and accessibility capability, not a normal widget library.

### Android

- explain clearly why accessibility access is needed
- avoid collecting or storing accessibility content unnecessarily
- follow Play policy requirements

### macOS

- accessibility/input control has significant privacy implications
- some App Store review contexts may be sensitive to automation features
- UI scripting depends on Accessibility trust and visible shell elements

### Windows

- elevated or secure desktop surfaces cannot be controlled normally
- shell shortcuts may have focus-dependent behavior

### Linux

- X11 automation can control the current user session
- behavior depends heavily on desktop environment and X11 availability

---

## Choosing the Right API

Use:

- `swipe()` when you want drag-like motion
- `scroll()` when you want list or wheel-style scrolling
- `threeFingerSwipe()` when you want platform-specific overview/workspace behavior
- `showWorkspaces()` or `switchWorkspaceLeft/Right()` when you want explicit desktop workspace intent
- node APIs only on Android
- `inputText()` when you want direct typing, `pasteText()` when clipboard content already exists

Avoid:

- assuming every desktop shell feature is generic across macOS, Windows, and Linux
- assuming desktop multi-touch APIs are real hardware-level touchpad gestures
- treating `success` as proof that the target app definitely changed state

---

## License

MIT License
