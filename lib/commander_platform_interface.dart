import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'commander_method_channel.dart';

abstract class CommanderPlatform extends PlatformInterface {
  /// Constructs a CommanderPlatform.
  CommanderPlatform() : super(token: _token);

  static final Object _token = Object();

  static CommanderPlatform _instance = MethodChannelCommander();

  /// The default instance of [CommanderPlatform] to use.
  ///
  /// Defaults to [MethodChannelCommander].
  static CommanderPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [CommanderPlatform] when
  /// they register themselves.
  static set instance(CommanderPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
