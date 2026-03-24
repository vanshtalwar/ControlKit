import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'controlkit_platform_interface.dart';

/// An implementation of [ControlKitPlatform] that uses method channels.
class MethodChannelControlKit extends ControlKitPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('com.januscaler.controlkit');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }
}
