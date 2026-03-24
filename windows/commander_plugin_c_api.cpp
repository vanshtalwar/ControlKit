#include "include/commander/commander_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "commander_plugin.h"

void CommanderPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  commander::CommanderPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
