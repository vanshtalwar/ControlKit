import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'controlkit_method_channel.dart';

abstract class ControlKitPlatform extends PlatformInterface {
  /// Constructs a ControlKitPlatform.
  ControlKitPlatform() : super(token: _token);

  static final Object _token = Object();

  static ControlKitPlatform _instance = MethodChannelControlKit();

  /// The default instance of [ControlKitPlatform] to use.
  ///
  /// Defaults to [MethodChannelControlKit].
  static ControlKitPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [ControlKitPlatform] when
  /// they register themselves.
  static set instance(ControlKitPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
