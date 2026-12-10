//
//  Generated file. Do not edit.
//

// clang-format off

#include "generated_plugin_registrant.h"

#include <fvp/fvp_plugin.h>
#include <kinetic_player/kinetic_player_plugin.h>
#include <os_media_controls/os_media_controls_plugin.h>
#include <screen_retriever_linux/screen_retriever_linux_plugin.h>
#include <universal_gamepad/gamepad_plugin.h>
#include <url_launcher_linux/url_launcher_plugin.h>
#include <vlc_player/vlc_player_plugin.h>
#include <window_manager/window_manager_plugin.h>

void fl_register_plugins(FlPluginRegistry* registry) {
  g_autoptr(FlPluginRegistrar) fvp_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "FvpPlugin");
  fvp_plugin_register_with_registrar(fvp_registrar);
  g_autoptr(FlPluginRegistrar) kinetic_player_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "KineticPlayerPlugin");
  kinetic_player_plugin_register_with_registrar(kinetic_player_registrar);
  g_autoptr(FlPluginRegistrar) os_media_controls_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "OsMediaControlsPlugin");
  os_media_controls_plugin_register_with_registrar(os_media_controls_registrar);
  g_autoptr(FlPluginRegistrar) screen_retriever_linux_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "ScreenRetrieverLinuxPlugin");
  screen_retriever_linux_plugin_register_with_registrar(screen_retriever_linux_registrar);
  g_autoptr(FlPluginRegistrar) universal_gamepad_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "GamepadPlugin");
  gamepad_plugin_register_with_registrar(universal_gamepad_registrar);
  g_autoptr(FlPluginRegistrar) url_launcher_linux_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "UrlLauncherPlugin");
  url_launcher_plugin_register_with_registrar(url_launcher_linux_registrar);
  g_autoptr(FlPluginRegistrar) vlc_player_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "VlcPlayerPlugin");
  vlc_player_plugin_register_with_registrar(vlc_player_registrar);
  g_autoptr(FlPluginRegistrar) window_manager_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "WindowManagerPlugin");
  window_manager_plugin_register_with_registrar(window_manager_registrar);
}
