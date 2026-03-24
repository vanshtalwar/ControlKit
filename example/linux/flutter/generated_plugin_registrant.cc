//
//  Generated file. Do not edit.
//

// clang-format off

#include "generated_plugin_registrant.h"

#include <commander/commander_plugin.h>

void fl_register_plugins(FlPluginRegistry* registry) {
  g_autoptr(FlPluginRegistrar) commander_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "CommanderPlugin");
  commander_plugin_register_with_registrar(commander_registrar);
}
