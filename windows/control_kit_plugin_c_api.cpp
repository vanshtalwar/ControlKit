#include "include/controlkit/control_kit_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "control_kit_plugin.h"

void ControlKitPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  controlkit::ControlKitPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
