import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'enums/enums.dart';
import 'models/models.dart';

typedef ServiceConnectionCallback = void Function(bool connected);

class ControlKit {
  static const MethodChannel _channel = MethodChannel('com.januscaler.controlkit');
  static const EventChannel _eventChannel =
      EventChannel('com.januscaler.controlkit/events');

  static ControlKit? _instance;

  static ControlKit get instance {
    _instance ??= ControlKit._();
    return _instance!;
  }

  ControlKit._();

  StreamSubscription? _eventSubscription;

  bool get isSupported => Platform.isAndroid || Platform.isMacOS || Platform.isWindows || Platform.isLinux;
  bool get isMacOS => Platform.isMacOS;
  bool get isWindows => Platform.isWindows;
  bool get isLinux => Platform.isLinux;
  bool get isDesktop => isMacOS || isWindows || isLinux;
  bool get isAndroid => Platform.isAndroid;

  Stream<bool> get connectionStream {
    return _eventChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        final eventType = event['event'] as String?;
        return eventType == 'onServiceConnected';
      }
      return false;
    });
  }

  void setConnectionCallback(ServiceConnectionCallback? callback) {
    _eventSubscription?.cancel();

    if (callback != null) {
      _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
        (event) {
          if (event is Map) {
            final eventType = event['event'] as String?;
            callback(eventType == 'onServiceConnected');
          }
        },
        onError: (error) {
          debugPrint('ControlKit event error: $error');
        },
      );
    }
  }

  void dispose() {
    _eventSubscription?.cancel();
    _eventSubscription = null;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PERMISSION METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<bool> isPermissionGranted() async {
    if (!isSupported) return false;

    try {
      final result = await _channel.invokeMethod<bool>('isPermissionGranted');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('ControlKit.isPermissionGranted error: ${e.message}');
      return false;
    }
  }

  Future<bool> requestPermission() async {
    if (!isSupported) return false;
    if (await isPermissionGranted()) return true;
    return openAccessibilitySettings();
  }

  Future<bool> openAccessibilitySettings() async {
    if (!isSupported) return false;

    try {
      final result =
          await _channel.invokeMethod<bool>('openAccessibilitySettings');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('ControlKit.openAccessibilitySettings error: ${e.message}');
      return false;
    }
  }

  Future<bool> isServiceRunning() async {
    if (!isSupported) return false;

    try {
      final result = await _channel.invokeMethod<bool>('isServiceRunning');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('ControlKit.isServiceRunning error: ${e.message}');
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SCREEN INFO METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<ScreenInfo?> getScreenSize() async {
    if (!isSupported) return null;

    try {
      final result =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('getScreenSize');
      if (result != null) {
        return ScreenInfo.fromMap(result.cast<String, dynamic>());
      }
      return null;
    } on PlatformException catch (e) {
      debugPrint('ControlKit.getScreenSize error: ${e.message}');
      return null;
    }
  }

  Future<AccessibilityNodeInfo?> getRootInActiveWindow() async {
    if (!Platform.isAndroid) return null;

    try {
      final result = await _channel
          .invokeMethod<Map<dynamic, dynamic>>('getRootInActiveWindow');
      if (result != null) {
        return AccessibilityNodeInfo.fromMap(result.cast<String, dynamic>());
      }
      return null;
    } on PlatformException catch (e) {
      debugPrint('ControlKit.getRootInActiveWindow error: ${e.message}');
      return null;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SINGLE TOUCH GESTURES
  // ═══════════════════════════════════════════════════════════════════════════

  Future<GestureResult> tap(
    double x,
    double y, {
    int duration = 100,
  }) async {
    return _executeGesture('tap', {
      'x': x,
      'y': y,
      'duration': duration,
    });
  }

  Future<GestureResult> doubleTap(
    double x,
    double y, {
    int delay = 100,
  }) async {
    return _executeGesture('doubleTap', {
      'x': x,
      'y': y,
      'delay': delay,
    });
  }

  Future<GestureResult> longPress(
    double x,
    double y, {
    int duration = 800,
  }) async {
    return _executeGesture('longPress', {
      'x': x,
      'y': y,
      'duration': duration,
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SWIPE GESTURES
  // ═══════════════════════════════════════════════════════════════════════════

  Future<GestureResult> swipe(
    double startX,
    double startY,
    double endX,
    double endY, {
    int duration = 300,
  }) async {
    return _executeGesture('swipe', {
      'startX': startX,
      'startY': startY,
      'endX': endX,
      'endY': endY,
      'duration': duration,
    });
  }

  Future<GestureResult> swipeUp({
    double? startY,
    double distance = 500,
    int duration = 300,
  }) async {
    return _executeGesture('swipeUp', {
      'startY': startY,
      'distance': distance,
      'duration': duration,
    });
  }

  Future<GestureResult> swipeDown({
    double? startY,
    double distance = 500,
    int duration = 300,
  }) async {
    return _executeGesture('swipeDown', {
      'startY': startY,
      'distance': distance,
      'duration': duration,
    });
  }

  Future<GestureResult> swipeLeft({
    double? startX,
    double distance = 500,
    int duration = 300,
  }) async {
    return _executeGesture('swipeLeft', {
      'startX': startX,
      'distance': distance,
      'duration': duration,
    });
  }

  Future<GestureResult> swipeRight({
    double? startX,
    double distance = 500,
    int duration = 300,
  }) async {
    return _executeGesture('swipeRight', {
      'startX': startX,
      'distance': distance,
      'duration': duration,
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SCROLL GESTURES
  // ═══════════════════════════════════════════════════════════════════════════

  Future<GestureResult> scroll(
    double startX,
    double startY,
    double endX,
    double endY, {
    int duration = 500,
  }) async {
    return _executeGesture('scroll', {
      'startX': startX,
      'startY': startY,
      'endX': endX,
      'endY': endY,
      'duration': duration,
    });
  }

  Future<GestureResult> scrollUp({
    double? startY,
    double distance = 500,
    int duration = 500,
  }) async {
    return _executeGesture('scrollUp', {
      'startY': startY,
      'distance': distance,
      'duration': duration,
    });
  }

  Future<GestureResult> scrollDown({
    double? startY,
    double distance = 500,
    int duration = 500,
  }) async {
    return _executeGesture('scrollDown', {
      'startY': startY,
      'distance': distance,
      'duration': duration,
    });
  }

  Future<GestureResult> scrollLeft({
    double? startX,
    double distance = 500,
    int duration = 500,
  }) async {
    return _executeGesture('scrollLeft', {
      'startX': startX,
      'distance': distance,
      'duration': duration,
    });
  }

  Future<GestureResult> scrollRight({
    double? startX,
    double distance = 500,
    int duration = 500,
  }) async {
    return _executeGesture('scrollRight', {
      'startX': startX,
      'distance': distance,
      'duration': duration,
    });
  }

  Future<GestureResult> fling(
    double startX,
    double startY,
    double endX,
    double endY, {
    int duration = 100,
  }) async {
    return _executeGesture('fling', {
      'startX': startX,
      'startY': startY,
      'endX': endX,
      'endY': endY,
      'duration': duration,
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TWO-FINGER GESTURES
  // ═══════════════════════════════════════════════════════════════════════════

  Future<GestureResult> pinch(
    double centerX,
    double centerY, {
    double distance = 200,
    int duration = 500,
  }) async {
    return _executeGesture('pinch', {
      'centerX': centerX,
      'centerY': centerY,
      'distance': distance,
      'duration': duration,
    });
  }

  Future<GestureResult> zoom(
    double centerX,
    double centerY, {
    double distance = 200,
    int duration = 500,
  }) async {
    return _executeGesture('zoom', {
      'centerX': centerX,
      'centerY': centerY,
      'distance': distance,
      'duration': duration,
    });
  }

  Future<GestureResult> twoFingerSwipe(
    double startX,
    double startY,
    double endX,
    double endY, {
    double spacing = 100,
    int duration = 300,
  }) async {
    return _executeGesture('twoFingerSwipe', {
      'startX': startX,
      'startY': startY,
      'endX': endX,
      'endY': endY,
      'spacing': spacing,
      'duration': duration,
    });
  }

  Future<GestureResult> twoFingerTap(
    double x,
    double y, {
    double spacing = 100,
    int duration = 100,
  }) async {
    return _executeGesture('twoFingerTap', {
      'x': x,
      'y': y,
      'spacing': spacing,
      'duration': duration,
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // MULTI-FINGER GESTURES
  // ═══════════════════════════════════════════════════════════════════════════

  Future<GestureResult> threeFingerSwipe({
    required String direction,
    double? startX,
    double? startY,
    double distance = 300,
    double spacing = 80,
    int duration = 300,
  }) async {
    return _executeGesture('threeFingerSwipe', {
      'direction': direction.toLowerCase(),
      'startX': startX,
      'startY': startY,
      'distance': distance,
      'spacing': spacing,
      'duration': duration,
    });
  }

  Future<GestureResult> fourFingerSwipe({
    required String direction,
    double? startX,
    double? startY,
    double distance = 300,
    double spacing = 80,
    int duration = 300,
  }) async {
    return _executeGesture('fourFingerSwipe', {
      'direction': direction,
      'startX': startX,
      'startY': startY,
      'distance': distance,
      'spacing': spacing,
      'duration': duration,
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DRAG OPERATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<GestureResult> drag(
    double startX,
    double startY,
    double endX,
    double endY, {
    int duration = 500,
  }) async {
    return _executeGesture('drag', {
      'startX': startX,
      'startY': startY,
      'endX': endX,
      'endY': endY,
      'duration': duration,
    });
  }

  Future<GestureResult> dragAndDrop(
    double startX,
    double startY,
    double endX,
    double endY, {
    int holdDuration = 500,
    int dragDuration = 500,
  }) async {
    return _executeGesture('dragAndDrop', {
      'startX': startX,
      'startY': startY,
      'endX': endX,
      'endY': endY,
      'holdDuration': holdDuration,
      'dragDuration': dragDuration,
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // KEY EVENTS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<GestureResult> pressBack() => _executeKeyAction('pressBack');
  Future<GestureResult> pressHome() => _executeKeyAction('pressHome');
  Future<GestureResult> pressRecents() => _executeKeyAction('pressRecents');
  Future<GestureResult> pressPowerDialog() =>
      _executeKeyAction('pressPowerDialog');
  Future<GestureResult> pressNotifications() =>
      _executeKeyAction('pressNotifications');
  Future<GestureResult> pressQuickSettings() =>
      _executeKeyAction('pressQuickSettings');
  Future<GestureResult> pressEnter() => _executeKeyAction('pressEnter');
  Future<GestureResult> pressTab() => _executeKeyAction('pressTab');
  Future<GestureResult> pressEscape() => _executeKeyAction('pressEscape');
  Future<GestureResult> pressDelete() => _executeKeyAction('pressDelete');
  Future<GestureResult> pressVolumeUp() => _executeKeyAction('pressVolumeUp');
  Future<GestureResult> pressVolumeDown() =>
      _executeKeyAction('pressVolumeDown');
  Future<GestureResult> pressBrightnessUp() {
    if (!isDesktop) return Future.value(GestureResult.platformNotSupported);
    return _executeKeyAction('pressBrightnessUp');
  }

  Future<GestureResult> pressBrightnessDown() {
    if (!isDesktop) return Future.value(GestureResult.platformNotSupported);
    return _executeKeyAction('pressBrightnessDown');
  }

  Future<GestureResult> showWorkspaces() {
    if (!isDesktop) return Future.value(GestureResult.platformNotSupported);
    return _executeKeyAction('showWorkspaces');
  }

  Future<GestureResult> switchWorkspaceLeft() {
    if (!isDesktop) return Future.value(GestureResult.platformNotSupported);
    return _executeKeyAction('switchWorkspaceLeft');
  }

  Future<GestureResult> switchWorkspaceRight() {
    if (!isDesktop) return Future.value(GestureResult.platformNotSupported);
    return _executeKeyAction('switchWorkspaceRight');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TEXT INPUT
  // ═══════════════════════════════════════════════════════════════════════════

  Future<GestureResult> inputText(String text) async {
    return _executeGesture('inputText', {'text': text});
  }

  Future<GestureResult> pasteText() => _executeKeyAction('pasteText');
  Future<GestureResult> clearText() => _executeKeyAction('clearText');

  // ═══════════════════════════════════════════════════════════════════════════
  // NODE INTERACTIONS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<GestureResult> clickNodeById(String id) async {
    return _executeGesture('clickNodeById', {'id': id});
  }

  Future<GestureResult> clickNodeByText(String text) async {
    return _executeGesture('clickNodeByText', {'text': text});
  }

  Future<List<AccessibilityNodeInfo>> findNodesByText(String text) async {
    if (!Platform.isAndroid) return [];

    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'findNodesByText',
        {'text': text},
      );

      if (result == null) return [];

      return result
          .map((e) => AccessibilityNodeInfo.fromMap(
                (e as Map<dynamic, dynamic>).cast<String, dynamic>(),
              ))
          .toList();
    } on PlatformException catch (e) {
      debugPrint('ControlKit.findNodesByText error: ${e.message}');
      return [];
    }
  }

  Future<List<AccessibilityNodeInfo>> findNodesById(String id) async {
    if (!Platform.isAndroid) return [];

    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'findNodesById',
        {'id': id},
      );

      if (result == null) return [];

      return result
          .map((e) => AccessibilityNodeInfo.fromMap(
                (e as Map<dynamic, dynamic>).cast<String, dynamic>(),
              ))
          .toList();
    } on PlatformException catch (e) {
      debugPrint('ControlKit.findNodesById error: ${e.message}');
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // INTERNAL HELPERS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<GestureResult> _executeGesture(
      String method, Map<String, dynamic> args) async {
    if (!isSupported) return GestureResult.platformNotSupported;

    try {
      await _channel.invokeMethod(method, args);
      return GestureResult.success;
    } on PlatformException catch (e) {
      return _handlePlatformException(e);
    }
  }

  Future<GestureResult> _executeKeyAction(String method) async {
    if (!isSupported) return GestureResult.platformNotSupported;

    try {
      await _channel.invokeMethod(method);
      return GestureResult.success;
    } on PlatformException catch (e) {
      return _handlePlatformException(e);
    }
  }

  GestureResult _handlePlatformException(PlatformException e) {
    debugPrint('ControlKit error: ${e.code} - ${e.message}');

    switch (e.code) {
      case 'SERVICE_NOT_RUNNING':
        return GestureResult.serviceNotRunning;
      case 'GESTURE_CANCELLED':
        return GestureResult.cancelled;
      case 'PERMISSION_DENIED':
        return GestureResult.permissionNotGranted;
      case 'UNSUPPORTED':
      case 'UNSUPPORTED_ACTION':
      case 'NOT_SUPPORTED':
        return GestureResult.platformNotSupported;
      default:
        return GestureResult.unknownError;
    }
  }
}
