# Changelog

All notable changes to this package will be documented in this file.

## 0.2.0

Updated package identity and platform integration for the `controlkit` release.

### Added

- Added Android resource override support for the accessibility service label and description via `controlkit_accessibility_service_label` and `controlkit_accessibility_service_description`.
- Added documentation for overriding the Android accessibility strings shown to users in system settings.

### Changed

- Renamed the published package identity from `commander` to `controlkit`.
- Updated user-facing branding, example app naming, docs, and generated plugin integration points to use `ControlKit`.
- Moved the native Android package and shared method/event channel namespace to `com.januscaler.controlkit`.
- Updated package metadata to point to the GitHub repository at `https://github.com/januscaler/commander`.

### Fixed

- Fixed stale macOS CocoaPods/Xcode references after the rename so builds use `ControlKitPlugin.swift` instead of the removed `CommanderPlugin.swift`.
- Fixed cross-platform native file and plugin registration naming drift after the rename so Flutter-generated registrants match the plugin sources on macOS, Windows, Linux, and Android.
- Fixed remaining project-wide old-name references in file contents and file paths.

## 0.1.0

Initial public release of `controlkit`.

### Added

- Added a shared `ControlKit` API for Android, macOS, Windows, and Linux.
- Added pointer gesture APIs including `tap`, `doubleTap`, `longPress`, `swipe`, `scroll`, `fling`, `drag`, and `dragAndDrop`.
- Added multi-touch and multi-finger APIs including `pinch`, `zoom`, `twoFingerSwipe`, `twoFingerTap`, `threeFingerSwipe`, and `fourFingerSwipe`.
- Added navigation and keyboard APIs including `pressBack`, `pressHome`, `pressRecents`, `pressNotifications`, `pressQuickSettings`, `pressPowerDialog`, `pressEnter`, `pressTab`, `pressEscape`, and `pressDelete`.
- Added media and desktop shell APIs including `pressVolumeUp`, `pressVolumeDown`, `pressBrightnessUp`, `pressBrightnessDown`, `showWorkspaces`, `switchWorkspaceLeft`, and `switchWorkspaceRight`.
- Added Android accessibility node APIs including `getRootInActiveWindow`, `clickNodeById`, `clickNodeByText`, `findNodesByText`, and `findNodesById`.
- Added service and permission helpers including `isPermissionGranted`, `requestPermission`, `openAccessibilitySettings`, `isServiceRunning`, `connectionStream`, and `setConnectionCallback`.
- Added a full example app that demonstrates the ControlKit API surface by category, including gestures, scrolling, navigation, text input, media controls, workspace switching, and Android node inspection.
- Added in-depth README documentation covering platform behavior, API expectations, limitations, setup requirements, result semantics, and example usage.

### Changed

- Updated desktop scrolling so `scroll()` and directional scroll helpers behave like wheel or touchpad scrolling instead of drag motion.
- Expanded desktop workspace support so `threeFingerSwipe` and explicit workspace APIs map to platform-specific workspace and overview actions.
- Improved the example app so unsupported actions are shown more clearly and platform-specific navigation mappings are explained in the UI.
- Updated documentation to explain that ControlKit returns immediate `GestureResult` acknowledgements but does not yet provide real-time per-action completion events.

### Fixed

- Fixed an example app build failure caused by an unresolved merge conflict in `example/lib/main.dart`.
- Fixed method channel naming drift in the Dart method-channel implementation and its test.
- Fixed Windows modifier-chord handling so shortcut-based actions such as paste, clear, recents, notifications, and quick settings work more reliably.
- Fixed Windows navigation mappings so:
  - `pressHome()` opens Start reliably
  - `pressNotifications()` maps to `Win + N`
  - `pressQuickSettings()` maps to `Win + A`
  - `pressPowerDialog()` is reported unsupported instead of using unsafe desktop behavior
- Fixed Linux text input keysym handling for per-character injection.
- Fixed Linux volume key handling by sending real XF86 media keys.
- Fixed Linux scroll behavior by using wheel-style X11 button events for vertical and horizontal scrolling.
- Fixed macOS quick settings so `pressQuickSettings()` opens Control Center through UI scripting.
- Fixed macOS workspace actions so `threeFingerSwipe`, `showWorkspaces()`, and workspace switching use the more reliable `System Events` shortcut path.
- Fixed macOS recents regression so `pressRecents()` again maps to the app switcher behavior.
- Fixed desktop navigation semantics so unsupported actions return `platformNotSupported` instead of silently succeeding.
- Fixed package analyzer issues before publishing by removing an unused import and an unnecessary library declaration.
