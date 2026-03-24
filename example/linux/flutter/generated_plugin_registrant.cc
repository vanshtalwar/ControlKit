//
//  Generated file. Do not edit.
//

// clang-format off

#include "generated_plugin_registrant.h"

#include <controlkit/control_kit_plugin.h>

void fl_register_plugins(FlPluginRegistry* registry) {
  g_autoptr(FlPluginRegistrar) controlkit_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "ControlKitPlugin");
  control_kit_plugin_register_with_registrar(controlkit_registrar);
}
