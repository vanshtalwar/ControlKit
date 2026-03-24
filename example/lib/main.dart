import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:commander/commander.dart';

void main() {
  runApp(const CommanderExampleApp());
}

class CommanderExampleApp extends StatelessWidget {
  const CommanderExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Commander Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const CommanderTestPage(),
    );
  }
}

class CommanderTestPage extends StatefulWidget {
  const CommanderTestPage({super.key});

  @override
  State<CommanderTestPage> createState() => _CommanderTestPageState();
}

class _CommanderTestPageState extends State<CommanderTestPage> {
  final Commander _controller = Commander.instance;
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
        title: const Text('Commander Test'),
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
          ? Colors.green.withOpacity(0.1)
          : _lastResult != null && _lastResult != GestureResult.success
              ? Colors.red.withOpacity(0.1)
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

  Widget _buildPermissionSection(ThemeData theme) {
    return _buildSection(theme, 'Permission', [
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
    ]);
  }

  Widget _buildGestureSection(ThemeData theme) {
    return _buildSection(theme, 'Gestures', [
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
      const Text('Swipe/Scroll:', style: TextStyle(fontWeight: FontWeight.bold)),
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
      const Text('Advanced:', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Scroll', () => _controller.scrollUp(duration: 500)),
            child: const Text('📜 Scroll'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Fling', () => _controller.fling(_x, _y + 200, _x, _y - 200)),
            child: const Text('⚡ Fling'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Drag', () => _controller.drag(_x, _y, _x + 200, _y)),
            child: const Text('👆 Drag'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Drag & Drop', () => _controller.dragAndDrop(_x, _y, _x + 200, _y)),
            child: const Text('Drag & Drop'),
          ),
        ],
      ),
      if (Platform.isAndroid) ...[
        const SizedBox(height: 12),
        const Text('Multi-touch (Android):', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton(
              onPressed: _isLoading ? null : () => _executeAction('Pinch', () => _controller.pinch(_x, _y)),
              child: const Text('🤏 Pinch'),
            ),
            ElevatedButton(
              onPressed: _isLoading ? null : () => _executeAction('Zoom', () => _controller.zoom(_x, _y)),
              child: const Text('🔍 Zoom'),
            ),
            ElevatedButton(
              onPressed: _isLoading ? null : () => _executeAction('2-Finger Tap', () => _controller.twoFingerTap(_x, _y)),
              child: const Text('2-Finger Tap'),
            ),
            ElevatedButton(
              onPressed: _isLoading ? null : () => _executeAction('3-Finger Swipe', () => _controller.threeFingerSwipe(direction: 'up')),
              child: const Text('3-Finger ↑'),
            ),
            ElevatedButton(
              onPressed: _isLoading ? null : () => _executeAction('4-Finger Swipe', () => _controller.fourFingerSwipe(direction: 'up')),
              child: const Text('4-Finger ↑'),
            ),
          ],
        ),
      ],
    ]);
  }

  Widget _buildNavigationSection(ThemeData theme) {
    return _buildSection(theme, 'Navigation Keys', [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _executeAction('Back', () => _controller.pressBack()),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Back'),
          ),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _executeAction('Home', () => _controller.pressHome()),
            icon: const Icon(Icons.home),
            label: const Text('Home'),
          ),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _executeAction('Recents', () => _controller.pressRecents()),
            icon: const Icon(Icons.apps),
            label: const Text('Recents'),
          ),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _executeAction('Notifications', () => _controller.pressNotifications()),
            icon: const Icon(Icons.notifications),
            label: const Text('Notifications'),
          ),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () => _executeAction('Quick Settings', () => _controller.pressQuickSettings()),
            icon: const Icon(Icons.settings),
            label: const Text('Quick Settings'),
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
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Vol Up', () => _controller.pressVolumeUp()),
            child: const Text('Vol +'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _executeAction('Vol Down', () => _controller.pressVolumeDown()),
            child: const Text('Vol -'),
          ),
        ],
      ),
    ]);
  }

  Widget _buildTextInputSection(ThemeData theme) {
    return _buildSection(theme, 'Text Input', [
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
            child: const Text('Find Nodes'),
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
            child: const Text('Get Tree'),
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
