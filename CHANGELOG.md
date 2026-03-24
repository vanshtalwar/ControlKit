# commander

A powerful Flutter plugin for device accessibility control and automation across Android, macOS, Windows, and Linux.

## Features

- **Cross-platform**: Works on Android, macOS, Windows, and Linux
- **Touch/Mouse Control**: Tap, double tap, long press, swipe, scroll, fling, drag
- **Keyboard Input**: Text input, paste, clear, key presses
- **Navigation**: Back, home, recents, notifications, quick settings
- **Android Exclusive**: Accessibility tree access, node interaction

## Installation

```yaml
dependencies:
  commander:
    path: ../
```

## Quick Start

```dart
import 'package:commander/commander.dart';

final commander = Commander.instance;

// Check permission
if (!await commander.isPermissionGranted()) {
  await commander.openAccessibilitySettings();
}

// Perform gestures
await commander.tap(500, 500);
await commander.swipeUp(distance: 300);
await commander.pressBack();
```

## Platform Support

| Platform | Implementation | Notes |
|----------|---------------|-------|
| Android | Accessibility Service | Full features including node interaction |
| macOS | CGEvent (Quartz) | Mouse/keyboard injection, requires Accessibility permission |
| Windows | SendInput API | Mouse/keyboard injection |
| Linux | XTest extension | X11/XWayland support |

## Documentation

See [README.md](README.md) for detailed documentation.

## Example

```bash
cd example
flutter run -d macos    # macOS
flutter run -d windows  # Windows  
flutter run -d linux    # Linux
flutter run -d <device> # Android
```

## License

MIT
