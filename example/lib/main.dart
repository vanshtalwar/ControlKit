import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:controlkit/controlkit.dart';

void main() {
  runApp(const ControlKitExampleApp());
}

class ControlKitExampleApp extends StatelessWidget {
  const ControlKitExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ControlKit Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ControlKitTestPage(),
    );
  }
}

class ControlKitTestPage extends StatefulWidget {
  const ControlKitTestPage({super.key});

  @override
  State<ControlKitTestPage> createState() => _ControlKitTestPageState();
}

class _ControlKitTestPageState extends State<ControlKitTestPage> {
  final ControlKit _controller = ControlKit.instance;
  ScreenInfo? _screenInfo;
  bool _isLoading = false;
  String _statusMessage = '';
  GestureResult? _lastResult;
  final List<String> _logMessages = [];
  final ScrollController _logScrollController = ScrollController();

  final TextEditingController _xController = TextEditingController(text: '500');
  final TextEditingController _yController = TextEditingController(text: '500');
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _nodeTextController = TextEditingController();
  final TextEditingController _nodeIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadScreenInfo();
    _controller.setConnectionCallback((connected) {
      setState(() {
        _addLog('Service ${connected ? 'connected' : 'disconnected'}');
      });
    });
  }

  @override
  void dispose() {
    _xController.dispose();
    _yController.dispose();
    _textController.dispose();
    _nodeTextController.dispose();
    _nodeIdController.dispose();
    _logScrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadScreenInfo() async {
    final info = await _controller.getScreenSize();
    if (mounted) {
      setState(() {
        _screenInfo = info;
        if (info != null) {
          _xController.text = (info.width / 2).round().toString();
          _yController.text = (info.height / 2).round().toString();
          _addLog(
            'getScreenSize() -> ${info.width}x${info.height}, density ${info.density.toStringAsFixed(2)}',
          );
        }
      });
    }
  }

  void _addLog(String message) {
    _logMessages.insert(0, '[${DateTime.now().toString().substring(11, 19)}] $message');
    if (_logMessages.length > 100) {
      _logMessages.removeLast();
    }
  }

  Future<void> _executeAction(String name, Future<GestureResult> Function() action) async {
    if (!_controller.isSupported) {
      setState(() {
        _statusMessage = 'Remote control is not supported on this platform';
        _lastResult = GestureResult.platformNotSupported;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Executing $name...';
    });

    try {
      final result = await action();
      setState(() {
        _lastResult = result;
        _statusMessage = '$name: ${_resultToString(result)}';
        _addLog('$name → ${_resultToString(result)}');
      });
    } catch (e) {
      setState(() {
        _lastResult = GestureResult.unknownError;
        _statusMessage = '$name error: $e';
        _addLog('$name → ERROR: $e');
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _resultToString(GestureResult result) {
    switch (result) {
      case GestureResult.success:
        return 'Success ✓';
      case GestureResult.cancelled:
        return 'Cancelled';
      case GestureResult.serviceNotRunning:
        return 'Service not running';
      case GestureResult.permissionNotGranted:
        return 'Permission not granted';
      case GestureResult.platformNotSupported:
        return 'Platform not supported';
      case GestureResult.unknownError:
        return 'Unknown error';
    }
  }

  double get _x => double.tryParse(_xController.text) ?? 500;
  double get _y => double.tryParse(_yController.text) ?? 500;

  String get _platformDemoHint {
    if (Platform.isAndroid) {
      return 'Android demonstrates the full API surface, including node inspection and multi-finger gestures.';
    }
    if (_controller.isDesktop) {
      return 'Desktop demos focus on pointer injection, keyboard shortcuts, workspace switching, and media controls.';
    }
    return 'This platform is not currently supported by ControlKit.';
  }

  bool _supportsNavigationAction(String action) {
    if (Platform.isAndroid) return true;

    switch (action) {
      case 'back':
      case 'recents':
        return _controller.isDesktop;
      case 'home':
        return Platform.isWindows || Platform.isLinux || Platform.isAndroid;
      case 'notifications':
      case 'quickSettings':
        return Platform.isAndroid || Platform.isWindows || (action == 'quickSettings' && Platform.isMacOS);
      case 'powerDialog':
        return Platform.isAndroid;
      default:
        return false;
    }
  }

  String _navigationActionDescription(String action) {
    if (Platform.isAndroid) {
      switch (action) {
        case 'back':
          return 'Android global Back action';
        case 'home':
          return 'Android Home action';
        case 'recents':
          return 'Android Recents overview';
        case 'notifications':
          return 'Android notifications shade';
        case 'quickSettings':
          return 'Android quick settings shade';
        case 'powerDialog':
          return 'Android system power dialog';
      }
    }

    if (Platform.isMacOS) {
      switch (action) {
        case 'back':
          return 'Maps to Command + [ for app/browser back navigation';
        case 'home':
          return 'Not supported on macOS';
        case 'recents':
          return 'Maps to Command + Tab app switcher';
        case 'notifications':
          return 'Not supported on macOS';
        case 'quickSettings':
          return 'Opens macOS Control Center for Wi-Fi, volume, brightness, and related system controls';
        case 'powerDialog':
          return 'Not supported on macOS';
      }
    }

    if (Platform.isLinux) {
      switch (action) {
        case 'back':
          return 'Maps to Alt + Left for desktop back navigation';
        case 'home':
          return 'Maps to the Super key / launcher overview';
        case 'recents':
          return 'Maps to Alt + Tab task switching';
        case 'notifications':
          return 'Not supported generically across Linux desktops';
        case 'quickSettings':
          return 'Not supported generically across Linux desktops';
        case 'powerDialog':
          return 'Not supported generically across Linux desktops';
      }
    }

    if (Platform.isWindows) {
      switch (action) {
        case 'back':
          return 'Maps to the browser back virtual key';
        case 'home':
          return 'Maps to the Start menu key';
        case 'recents':
          return 'Maps to Win + Tab';
        case 'notifications':
          return 'Maps to Win + N';
        case 'quickSettings':
          return 'Maps to Win + A';
        case 'powerDialog':
          return 'Not exposed to avoid unsafe Alt + F4 behavior';
      }
    }

    return 'Navigation action';
  }

  Widget _buildNavigationButton({
    required String action,
    required String label,
    required IconData icon,
    required Future<GestureResult> Function() onPressed,
  }) {
    final supported = _supportsNavigationAction(action);
    return Tooltip(
      message: _navigationActionDescription(action),
      child: ElevatedButton.icon(
        onPressed: _isLoading || !supported
            ? null
            : () => _executeAction(label, onPressed),
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }

  String get _platformName {
    if (Platform.isAndroid) return 'Android';
    if (Platform.isIOS) return 'iOS (Not Supported)';
    if (Platform.isMacOS) return 'macOS';
    if (Platform.isWindows) return 'Windows';
    if (Platform.isLinux) return 'Linux';
    return 'Unknown';
  }

  IconData get _platformIcon {
    if (Platform.isAndroid) return Icons.android;
    if (Platform.isIOS) return Icons.phone_iphone;
    if (Platform.isMacOS) return Icons.laptop_mac;
    if (Platform.isWindows) return Icons.desktop_windows;
    if (Platform.isLinux) return Icons.computer;
    return Icons.devices;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ControlKit Demo'),
        backgroundColor: theme.colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: () => setState(() => _logMessages.clear()),
            tooltip: 'Clear logs',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildStatusCard(theme),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildOverviewSection(theme),
                  const SizedBox(height: 16),
                  _buildPermissionSection(theme),
                  const SizedBox(height: 16),
                  _buildCoordinateInput(theme),
                  const SizedBox(height: 16),
                  _buildGestureSection(theme),
                  const SizedBox(height: 16),
                  _buildNavigationSection(theme),
                  const SizedBox(height: 16),
                  _buildTextInputSection(theme),
                  if (Platform.isAndroid) ...[
                    const SizedBox(height: 16),
                    _buildNodeSection(theme),
                  ],
                  const SizedBox(height: 16),
                  _buildLogSection(theme),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: _lastResult == GestureResult.success
          ? Colors.green.withValues(alpha: 0.1)
          : _lastResult != null && _lastResult != GestureResult.success
              ? Colors.red.withValues(alpha: 0.1)
              : theme.colorScheme.surfaceContainerHighest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_platformIcon, size: 20),
              const SizedBox(width: 8),
              Text(
                _platformName,
                style: theme.textTheme.titleMedium,
              ),
              const Spacer(),
              if (_isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (_screenInfo != null)
            Text(
              'Screen: ${_screenInfo!.width}x${_screenInfo!.height} (density: ${_screenInfo!.density.toStringAsFixed(2)})',
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: 4),
          Text(
            _statusMessage.isEmpty ? 'Ready' : _statusMessage,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewSection(ThemeData theme) {
    return _buildSection(theme, 'API Demo Overview', [
      Text(
        'This example app is organized by ControlKit API category so developers can see what each method does and trigger it directly.',
        style: theme.textTheme.bodyMedium,
      ),
      const SizedBox(height: 8),
      Text(_platformDemoHint, style: theme.textTheme.bodySmall),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: const [
          Chip(label: Text('Permissions')),
          Chip(label: Text('Screen Info')),
          Chip(label: Text('Tap / Swipe / Scroll')),
          Chip(label: Text('Drag / Fling')),
          Chip(label: Text('Keyboard / Media')),
          Chip(label: Text('Text Input')),
          Chip(label: Text('Workspace Switching')),
          Chip(label: Text('Android Node APIs')),
        ],
      ),
    ]);
  }

  Widget _buildPermissionSection(ThemeData theme) {
    return _buildSection(theme, 'Permission', [
      Text(
        'Use these APIs first in real apps. Desktop platforms usually require accessibility/input permissions before injection works.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 12),
      FutureBuilder<bool>(
        future: _controller.isPermissionGranted(),
        builder: (context, snapshot) {
          final granted = snapshot.data ?? false;
          return ListTile(
            leading: Icon(
              granted ? Icons.check_circle : Icons.error,
              color: granted ? Colors.green : Colors.red,
            ),
            title: Text(granted ? 'Permission granted' : 'Permission not granted'),
            subtitle: Text(_controller.isDesktop 
                ? (granted ? 'Input injection enabled' : 'Enable in System Settings')
                : (granted ? 'Service is enabled' : 'Enable in Settings > Accessibility')),
            trailing: ElevatedButton(
              onPressed: granted
                  ? null
                  : () async {
                      final opened = await _controller.requestPermission();
                      setState(() {
                        _addLog('Open Settings → ${opened ? "opened" : "failed"}');
                      });
                      // Reload permission state after a delay
                      Future.delayed(const Duration(seconds: 1), () {
                        if (mounted) setState(() {});
                      });
                    },
              child: const Text('Enable'),
            ),
          );
        },
      ),
      if (Platform.isAndroid)
        FutureBuilder<bool>(
          future: _controller.isServiceRunning(),
          builder: (context, snapshot) {
            final running = snapshot.data ?? false;
            return ListTile(
              leading: Icon(
                running ? Icons.play_circle_filled : Icons.pause_circle,
                color: running ? Colors.green : Colors.orange,
              ),
              title: Text(running ? 'Service running' : 'Service not running'),
              dense: true,
            );
          },
        ),
    ]);
  }

  Widget _buildCoordinateInput(ThemeData theme) {
    return _buildSection(theme, 'Coordinates', [
      Text(
        'These coordinates are used by tap, long press, pinch, zoom, and the direct gesture demos below.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _xController,
              decoration: const InputDecoration(
                labelText: 'X',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              controller: _yController,
              decoration: const InputDecoration(
                labelText: 'Y',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _isLoading
                ? null
                : () async {
                    await _loadScreenInfo();
                    if (!mounted || _screenInfo == null) return;
                    setState(() {
                      _statusMessage = 'getScreenSize(): ${_screenInfo!.width} x ${_screenInfo!.height}';
                    });
                  },
            icon: const Icon(Icons.monitor),
            label: const Text('Reload getScreenSize()'),
          ),
          OutlinedButton.icon(
            onPressed: _isLoading || _screenInfo == null
                ? null
                : () {
                    setState(() {
                      _xController.text =
                          (_screenInfo!.width / 2).round().toString();
                      _yController.text =
                          (_screenInfo!.height / 2).round().toString();
                      _addLog('Coordinate preset -> screen center');
                    });
                  },
            icon: const Icon(Icons.center_focus_strong),
            label: const Text('Use Screen Center'),
          ),
        ],
      ),
    ]);
  }

  Widget _buildGestureSection(ThemeData theme) {
    return _buildSection(theme, 'Gestures', [
      Text(
        'Every button below calls the matching ControlKit gesture API so you can compare the helper methods with the direct coordinate-based ones.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 12),
      const Text('Basic touch:', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _executeAction('Tap', () => _controller.tap(_x, _y)),
            icon: const Icon(Icons.touch_app),
            label: const Text('Tap'),
          ),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _executeAction('Double Tap', () => _controller.doubleTap(_x, _y)),
            icon: const Icon(Icons.double_arrow),
            label: const Text('Double Tap'),
          ),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _executeAction('Long Press', () => _controller.longPress(_x, _y)),
            icon: const Icon(Icons.timer),
            label: const Text('Long Press'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      const Text(
        'Direct coordinate gestures:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'swipe(startX, startY, endX, endY)',
                      () => _controller.swipe(_x, _y, _x + 220, _y),
                    ),
            child: const Text('swipe()'),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'scroll(startX, startY, endX, endY)',
                      () => _controller.scroll(_x, _y + 120, _x, _y - 120),
                    ),
            child: const Text('scroll()'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      const Text(
        'Directional swipe helpers:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Swipe Up', () => _controller.swipeUp()),
            child: const Text('↑ Up'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Swipe Down', () => _controller.swipeDown()),
            child: const Text('↓ Down'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Swipe Left', () => _controller.swipeLeft()),
            child: const Text('← Left'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Swipe Right', () => _controller.swipeRight()),
            child: const Text('→ Right'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      const Text(
        'Wheel / touchpad-style scrolling:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Text(
        _controller.isDesktop
            ? 'On desktop, these methods emulate real mouse-wheel or two-finger touchpad scrolling rather than a drag gesture.'
            : 'On mobile platforms, these helpers demonstrate scroll-like motion using the available gesture backend.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'scrollUp()',
                      () => _controller.scrollUp(duration: 500),
                    ),
            child: const Text('scrollUp()'),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'scrollDown()',
                      () => _controller.scrollDown(duration: 500),
                    ),
            child: const Text('scrollDown()'),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'scrollLeft()',
                      () => _controller.scrollLeft(duration: 500),
                    ),
            child: const Text('scrollLeft()'),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'scrollRight()',
                      () => _controller.scrollRight(duration: 500),
                    ),
            child: const Text('scrollRight()'),
          ),
        ],
      ),
      if (_controller.isDesktop) ...[
        const SizedBox(height: 12),
        const Text(
          'Desktop scroll recipes:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => _executeAction(
                        'Mouse wheel up',
                        () => _controller.scroll(
                          _x,
                          _y,
                          _x,
                          _y - 220,
                          duration: 350,
                        ),
                      ),
              child: const Text('Mouse wheel up'),
            ),
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => _executeAction(
                        'Mouse wheel down',
                        () => _controller.scroll(
                          _x,
                          _y,
                          _x,
                          _y + 220,
                          duration: 350,
                        ),
                      ),
              child: const Text('Mouse wheel down'),
            ),
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => _executeAction(
                        'Touchpad scroll left',
                        () => _controller.scroll(
                          _x,
                          _y,
                          _x - 220,
                          _y,
                          duration: 350,
                        ),
                      ),
              child: const Text('Touchpad left'),
            ),
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => _executeAction(
                        'Touchpad scroll right',
                        () => _controller.scroll(
                          _x,
                          _y,
                          _x + 220,
                          _y,
                          duration: 350,
                        ),
                      ),
              child: const Text('Touchpad right'),
            ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      const Text('Motion demos:', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'fling()',
                      () => _controller.fling(
                        _x,
                        _y + 200,
                        _x,
                        _y - 200,
                      ),
                    ),
            child: const Text('fling()'),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'drag()',
                      () => _controller.drag(_x, _y, _x + 200, _y),
                    ),
            child: const Text('drag()'),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'dragAndDrop()',
                      () => _controller.dragAndDrop(_x, _y, _x + 200, _y),
                    ),
            child: const Text('dragAndDrop()'),
          ),
        ],
      ),
      if (Platform.isAndroid || _controller.isDesktop) ...[
        const SizedBox(height: 12),
        Text(
          Platform.isAndroid
              ? 'Multi-touch and platform gestures:'
              : 'macOS/Desktop workspace gestures:',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (_controller.isDesktop)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'On macOS, these mirror the common three-finger swipe directions: up/down for overview-style system views and left/right for workspace switching.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (Platform.isAndroid) ...[
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () => _executeAction(
                          'pinch()',
                          () => _controller.pinch(_x, _y),
                        ),
                child: const Text('pinch()'),
              ),
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () => _executeAction(
                          'zoom()',
                          () => _controller.zoom(_x, _y),
                        ),
                child: const Text('zoom()'),
              ),
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () => _executeAction(
                          'twoFingerSwipe()',
                          () => _controller.twoFingerSwipe(
                            _x - 120,
                            _y,
                            _x + 120,
                            _y,
                          ),
                        ),
                child: const Text('twoFingerSwipe()'),
              ),
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () => _executeAction(
                          'twoFingerTap()',
                          () => _controller.twoFingerTap(_x, _y),
                        ),
                child: const Text('twoFingerTap()'),
              ),
            ],
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => _executeAction(
                        "threeFingerSwipe(direction: 'up')",
                        () => _controller.threeFingerSwipe(direction: 'up'),
                      ),
              child: const Text('3-finger up'),
            ),
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => _executeAction(
                        "threeFingerSwipe(direction: 'down')",
                        () => _controller.threeFingerSwipe(direction: 'down'),
                      ),
              child: const Text('3-finger down'),
            ),
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => _executeAction(
                        "threeFingerSwipe(direction: 'left')",
                        () => _controller.threeFingerSwipe(direction: 'left'),
                      ),
              child: const Text('3-finger left'),
            ),
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => _executeAction(
                        "threeFingerSwipe(direction: 'right')",
                        () => _controller.threeFingerSwipe(direction: 'right'),
                      ),
              child: const Text('3-finger right'),
            ),
            if (Platform.isAndroid)
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () => _executeAction(
                          "fourFingerSwipe(direction: 'up')",
                          () => _controller.fourFingerSwipe(direction: 'up'),
                        ),
                child: const Text('4-finger up'),
              ),
          ],
        ),
      ],
    ]);
  }

  Widget _buildNavigationSection(ThemeData theme) {
    return _buildSection(theme, 'Navigation Keys', [
      Text(
        'These demos cover the system navigation, keyboard, workspace, volume, and brightness APIs exposed by ControlKit.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 12),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current platform mappings',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Text('Back: ${_navigationActionDescription('back')}',
                style: theme.textTheme.bodySmall),
            Text('Home: ${_navigationActionDescription('home')}',
                style: theme.textTheme.bodySmall),
            Text('Recents: ${_navigationActionDescription('recents')}',
                style: theme.textTheme.bodySmall),
            Text(
              'Notifications: ${_navigationActionDescription('notifications')}',
              style: theme.textTheme.bodySmall,
            ),
            Text(
              'Quick Settings: ${_navigationActionDescription('quickSettings')}',
              style: theme.textTheme.bodySmall,
            ),
            Text(
              'Power Dialog: ${_navigationActionDescription('powerDialog')}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _buildNavigationButton(
            action: 'back',
            label: 'Back',
            icon: Icons.arrow_back,
            onPressed: () => _controller.pressBack(),
          ),
          _buildNavigationButton(
            action: 'home',
            label: 'Home',
            icon: Icons.home,
            onPressed: () => _controller.pressHome(),
          ),
          _buildNavigationButton(
            action: 'recents',
            label: 'Recents',
            icon: Icons.apps,
            onPressed: () => _controller.pressRecents(),
          ),
          _buildNavigationButton(
            action: 'notifications',
            label: 'Notifications',
            icon: Icons.notifications,
            onPressed: () => _controller.pressNotifications(),
          ),
          _buildNavigationButton(
            action: 'quickSettings',
            label: 'Quick Settings',
            icon: Icons.settings,
            onPressed: () => _controller.pressQuickSettings(),
          ),
          _buildNavigationButton(
            action: 'powerDialog',
            label: 'Power Dialog',
            icon: Icons.power_settings_new,
            onPressed: () => _controller.pressPowerDialog(),
          ),
        ],
      ),
      const SizedBox(height: 12),
      const Text('Keys:', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Enter', () => _controller.pressEnter()),
            child: const Text('Enter'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Tab', () => _controller.pressTab()),
            child: const Text('Tab'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Escape', () => _controller.pressEscape()),
            child: const Text('Escape'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Delete', () => _controller.pressDelete()),
            child: const Text('Delete'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      const Text(
        'Media controls:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Volume Up', () => _controller.pressVolumeUp()),
            child: const Text('Vol +'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Volume Down', () => _controller.pressVolumeDown()),
            child: const Text('Vol -'),
          ),
          if (_controller.isDesktop)
            ElevatedButton(
              onPressed: _isLoading ? null : () => _executeAction('Brightness Up', () => _controller.pressBrightnessUp()),
              child: const Text('Brightness +'),
            ),
          if (_controller.isDesktop)
            ElevatedButton(
              onPressed: _isLoading ? null : () => _executeAction('Brightness Down', () => _controller.pressBrightnessDown()),
              child: const Text('Brightness -'),
            ),
        ],
      ),
      const SizedBox(height: 12),
      const Text(
        'Keyboard event recipes:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Text(
        'These examples show how low-level key APIs can be composed for real desktop flows such as focus traversal, dismissing dialogs, and switching UI state.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'Tab x3 focus traversal',
                      () async {
                        await _controller.pressTab();
                        await _controller.pressTab();
                        return _controller.pressTab();
                      },
                    ),
            child: const Text('Tab x3'),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'Escape then Enter',
                      () async {
                        await _controller.pressEscape();
                        return _controller.pressEnter();
                      },
                    ),
            child: const Text('Escape + Enter'),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _executeAction(
                      'Backspace cleanup',
                      () async {
                        await _controller.pressDelete();
                        return _controller.pressDelete();
                      },
                    ),
            child: const Text('Delete x2'),
          ),
        ],
      ),
      if (_controller.isDesktop) ...[
        const SizedBox(height: 12),
        const Text(
          'Desktop workspaces:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton(
              onPressed: _isLoading ? null : () => _executeAction('showWorkspaces()', () => _controller.showWorkspaces()),
              child: const Text('showWorkspaces()'),
            ),
            ElevatedButton(
              onPressed: _isLoading ? null : () => _executeAction('switchWorkspaceLeft()', () => _controller.switchWorkspaceLeft()),
              child: const Text('switchWorkspaceLeft()'),
            ),
            ElevatedButton(
              onPressed: _isLoading ? null : () => _executeAction('switchWorkspaceRight()', () => _controller.switchWorkspaceRight()),
              child: const Text('switchWorkspaceRight()'),
            ),
          ],
        ),
      ],
    ]);
  }

  Widget _buildTextInputSection(ThemeData theme) {
    return _buildSection(theme, 'Text Input', [
      Text(
        'Focus any text field, then use these APIs to inject characters, paste clipboard contents, or clear the current value.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _textController,
        decoration: const InputDecoration(
          labelText: 'Text to input',
          border: OutlineInputBorder(),
          suffixIcon: Icon(Icons.text_fields),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton.icon(
            onPressed: _isLoading || _textController.text.isEmpty
                ? null
                : () => _executeAction('Input Text', () => _controller.inputText(_textController.text)),
            icon: const Icon(Icons.keyboard),
            label: const Text('Input'),
          ),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _executeAction('Paste', () => _controller.pasteText()),
            icon: const Icon(Icons.content_paste),
            label: const Text('Paste'),
          ),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _executeAction('Clear', () => _controller.clearText()),
            icon: const Icon(Icons.clear),
            label: const Text('Clear'),
          ),
        ],
      ),
    ]);
  }

  Widget _buildNodeSection(ThemeData theme) {
    return _buildSection(theme, 'Node Interaction (Android Only)', [
      Text(
        'These Android-only APIs let you inspect the accessibility tree and interact with elements by text or view ID.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _nodeTextController,
        decoration: const InputDecoration(
          labelText: 'Find by text',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _nodeIdController,
        decoration: const InputDecoration(
          labelText: 'Find by ID (e.g., com.app:id/button)',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton(
            onPressed: _isLoading || _nodeTextController.text.isEmpty
                ? null
                : () => _executeAction('Click by Text', () => _controller.clickNodeByText(_nodeTextController.text)),
            child: const Text('Click by Text'),
          ),
          ElevatedButton(
            onPressed: _isLoading || _nodeIdController.text.isEmpty
                ? null
                : () => _executeAction('Click by ID', () => _controller.clickNodeById(_nodeIdController.text)),
            child: const Text('Click by ID'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () async {
              final nodes = await _controller.findNodesByText(_nodeTextController.text);
              setState(() {
                _addLog('Found ${nodes.length} nodes with text "${_nodeTextController.text}"');
                for (final node in nodes.take(5)) {
                  _addLog('  - ${node.text} @ ${node.bounds}');
                }
              });
            },
            child: const Text('findNodesByText()'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () async {
              final nodes = await _controller.findNodesById(_nodeIdController.text);
              setState(() {
                _addLog('Found ${nodes.length} nodes with id "${_nodeIdController.text}"');
                for (final node in nodes.take(5)) {
                  _addLog('  - ${node.className} ${node.text} @ ${node.bounds}');
                }
              });
            },
            child: const Text('findNodesById()'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () async {
              final root = await _controller.getRootInActiveWindow();
              setState(() {
                if (root != null) {
                  _addLog('Root node: ${root.className}');
                  _addLog('  Package: ${root.packageName}');
                  _addLog('  Children: ${root.childCount}');
                } else {
                  _addLog('No root node available');
                }
              });
            },
            child: const Text('getRootInActiveWindow()'),
          ),
        ],
      ),
    ]);
  }

  Widget _buildLogSection(ThemeData theme) {
    return _buildSection(theme, 'Log', [
      Container(
        height: 200,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: _logMessages.isEmpty
            ? const Center(child: Text('No logs yet'))
            : ListView.builder(
                controller: _logScrollController,
                padding: const EdgeInsets.all(8),
                itemCount: _logMessages.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      _logMessages[index],
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                    ),
                  );
                },
              ),
      ),
    ]);
  }

  Widget _buildSection(ThemeData theme, String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
