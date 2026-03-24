import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'commander_platform_interface.dart';

/// An implementation of [CommanderPlatform] that uses method channels.
class MethodChannelCommander extends CommanderPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('com.anomaly.commander');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }
}
