#include "include/controlkit/control_kit_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>
#include <sys/utsname.h>
#include <algorithm>
#include <cstring>
#include <vector>
#include <thread>
#include <chrono>

#ifndef CONTROLKIT_HAS_X11
#define CONTROLKIT_HAS_X11 0
#endif

#if CONTROLKIT_HAS_X11
#include <X11/Xlib.h>
#include <X11/keysym.h>
#include <X11/XF86keysym.h>
#include <X11/extensions/XTest.h>
#endif

#define CONTROLKIT_PLUGIN(obj) \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), controlkit_plugin_get_type(), \
                              ControlKitPlugin))

struct _ControlKitPlugin {
  GObject parent_instance;
  FlMethodChannel* method_channel;
  FlEventChannel* event_channel;
#if CONTROLKIT_HAS_X11
  Display* x_display;
#else
  void* x_display;
#endif
};

G_DEFINE_TYPE(ControlKitPlugin, controlkit_plugin, g_object_get_type())

FlMethodResponse* get_platform_version() {
  struct utsname uname_data = {};
  uname(&uname_data);
  g_autofree gchar* version =
      g_strdup_printf("Linux %s", uname_data.version);
  g_autoptr(FlValue) result = fl_value_new_string(version);
  return FL_METHOD_RESPONSE(fl_method_success_response_new(result));
}

#if CONTROLKIT_HAS_X11
static Display* get_x_display(ControlKitPlugin* self) {
  if (!self->x_display) {
    self->x_display = XOpenDisplay(nullptr);
  }
  return self->x_display;
}

static void move_mouse(ControlKitPlugin* self, int x, int y) {
  Display* display = get_x_display(self);
  if (!display) return;
  
  XTestFakeMotionEvent(display, -1, x, y, CurrentTime);
  XFlush(display);
}

static void click_mouse(ControlKitPlugin* self, int button, int duration_ms) {
  Display* display = get_x_display(self);
  if (!display) return;
  
  XTestFakeButtonEvent(display, button, True, CurrentTime);
  std::this_thread::sleep_for(std::chrono::milliseconds(duration_ms));
  XTestFakeButtonEvent(display, button, False, CurrentTime);
  XFlush(display);
}

static void tap_at(ControlKitPlugin* self, int x, int y, int duration_ms) {
  move_mouse(self, x, y);
  click_mouse(self, 1, duration_ms);
}

static void swipe(ControlKitPlugin* self, int start_x, int start_y, int end_x, int end_y, int duration_ms) {
  Display* display = get_x_display(self);
  if (!display) return;
  
  int steps = 20;
  int step_delay = duration_ms / steps;
  
  double dx = (double)(end_x - start_x) / steps;
  double dy = (double)(end_y - start_y) / steps;
  
  move_mouse(self, start_x, start_y);
  XTestFakeButtonEvent(display, 1, True, CurrentTime);
  XFlush(display);
  
  for (int i = 1; i <= steps; i++) {
    int x = start_x + (int)(dx * i);
    int y = start_y + (int)(dy * i);
    XTestFakeMotionEvent(display, -1, x, y, CurrentTime);
    XFlush(display);
    std::this_thread::sleep_for(std::chrono::milliseconds(step_delay));
  }
  
  XTestFakeButtonEvent(display, 1, False, CurrentTime);
  XFlush(display);
}

static void scroll_mouse(ControlKitPlugin* self,
                         int x,
                         int y,
                         int amount,
                         const gchar* direction) {
  Display* display = get_x_display(self);
  if (!display) return;

  move_mouse(self, x, y);

  int button = 0;
  if (strcmp(direction, "up") == 0) {
    button = 4;
  } else if (strcmp(direction, "down") == 0) {
    button = 5;
  } else if (strcmp(direction, "left") == 0) {
    button = 6;
  } else if (strcmp(direction, "right") == 0) {
    button = 7;
  }

  if (button == 0) return;

  int steps = std::max(1, amount / 80);
  for (int i = 0; i < steps; ++i) {
    XTestFakeButtonEvent(display, button, True, CurrentTime);
    XTestFakeButtonEvent(display, button, False, CurrentTime);
    XFlush(display);
    std::this_thread::sleep_for(std::chrono::milliseconds(12));
  }
}

static void press_key(ControlKitPlugin* self, unsigned int keycode) {
  Display* display = get_x_display(self);
  if (!display) return;
  
  XTestFakeKeyEvent(display, keycode, True, CurrentTime);
  XFlush(display);
  std::this_thread::sleep_for(std::chrono::milliseconds(50));
  XTestFakeKeyEvent(display, keycode, False, CurrentTime);
  XFlush(display);
}

static void press_key_with_mod(ControlKitPlugin* self, unsigned int keycode, unsigned int mod_keycode) {
  Display* display = get_x_display(self);
  if (!display) return;
  
  XTestFakeKeyEvent(display, mod_keycode, True, CurrentTime);
  XFlush(display);
  std::this_thread::sleep_for(std::chrono::milliseconds(10));
  
  XTestFakeKeyEvent(display, keycode, True, CurrentTime);
  XFlush(display);
  std::this_thread::sleep_for(std::chrono::milliseconds(50));
  
  XTestFakeKeyEvent(display, keycode, False, CurrentTime);
  XFlush(display);
  std::this_thread::sleep_for(std::chrono::milliseconds(10));
  
  XTestFakeKeyEvent(display, mod_keycode, False, CurrentTime);
  XFlush(display);
}

static void press_key_combo(ControlKitPlugin* self,
                            const std::vector<KeySym>& modifiers,
                            KeySym key) {
  Display* display = get_x_display(self);
  if (!display) return;

  std::vector<KeyCode> modifier_keycodes;
  modifier_keycodes.reserve(modifiers.size());

  for (KeySym modifier : modifiers) {
    KeyCode keycode = XKeysymToKeycode(display, modifier);
    if (keycode == 0) return;
    modifier_keycodes.push_back(keycode);
  }

  KeyCode keycode = XKeysymToKeycode(display, key);
  if (keycode == 0) return;

  for (KeyCode modifier_keycode : modifier_keycodes) {
    XTestFakeKeyEvent(display, modifier_keycode, True, CurrentTime);
    XFlush(display);
    std::this_thread::sleep_for(std::chrono::milliseconds(10));
  }

  XTestFakeKeyEvent(display, keycode, True, CurrentTime);
  XFlush(display);
  std::this_thread::sleep_for(std::chrono::milliseconds(50));
  XTestFakeKeyEvent(display, keycode, False, CurrentTime);
  XFlush(display);
  std::this_thread::sleep_for(std::chrono::milliseconds(10));

  for (auto it = modifier_keycodes.rbegin(); it != modifier_keycodes.rend(); ++it) {
    XTestFakeKeyEvent(display, *it, False, CurrentTime);
    XFlush(display);
  }
}

static void input_text(ControlKitPlugin* self, const gchar* text) {
  Display* display = get_x_display(self);
  if (!display) return;
  
  for (const gchar* p = text; *p; p++) {
    char c = *p;
    char key_string[2] = {c, '\0'};
    KeySym keysym = XStringToKeysym(key_string);
    if (keysym == NoSymbol) continue;
    
    KeyCode keycode = XKeysymToKeycode(display, keysym);
    if (keycode == 0) continue;
    
    XTestFakeKeyEvent(display, keycode, True, CurrentTime);
    XFlush(display);
    std::this_thread::sleep_for(std::chrono::milliseconds(10));
    XTestFakeKeyEvent(display, keycode, False, CurrentTime);
    XFlush(display);
    std::this_thread::sleep_for(std::chrono::milliseconds(10));
  }
}
#endif

static double get_double(FlValue* args, const gchar* key, double default_val) {
  if (!args || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) return default_val;
  FlValue* val = fl_value_lookup_string(args, key);
  if (!val) return default_val;
  if (fl_value_get_type(val) == FL_VALUE_TYPE_FLOAT) return fl_value_get_float(val);
  if (fl_value_get_type(val) == FL_VALUE_TYPE_INT) return (double)fl_value_get_int(val);
  return default_val;
}

static gint get_int(FlValue* args, const gchar* key, gint default_val) {
  if (!args || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) return default_val;
  FlValue* val = fl_value_lookup_string(args, key);
  if (!val) return default_val;
  if (fl_value_get_type(val) == FL_VALUE_TYPE_INT) return fl_value_get_int(val);
  if (fl_value_get_type(val) == FL_VALUE_TYPE_FLOAT) return (gint)fl_value_get_float(val);
  return default_val;
}

static const gchar* get_string(FlValue* args, const gchar* key) {
  if (!args || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) return "";
  FlValue* val = fl_value_lookup_string(args, key);
  if (!val || fl_value_get_type(val) != FL_VALUE_TYPE_STRING) return "";
  return fl_value_get_string(val);
}

static void controlkit_plugin_handle_method_call(
    ControlKitPlugin* self,
    FlMethodCall* method_call) {
#if CONTROLKIT_HAS_X11
  g_autoptr(FlMethodResponse) response = nullptr;
  const gchar* method = fl_method_call_get_name(method_call);
  FlValue* args = fl_method_call_get_args(method_call);
  
  Display* display = get_x_display(self);
  
  if (strcmp(method, "isServiceRunning") == 0) {
    g_autoptr(FlValue) result = fl_value_new_bool(display != nullptr);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(result));
  }
  else if (strcmp(method, "isPermissionGranted") == 0) {
    g_autoptr(FlValue) result = fl_value_new_bool(display != nullptr);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(result));
  }
  else if (strcmp(method, "openAccessibilitySettings") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "getScreenSize") == 0) {
    if (display) {
      Screen* screen = DefaultScreenOfDisplay(display);
      g_autoptr(FlValue) result = fl_value_new_map();
      fl_value_set_string_take(result, "width", fl_value_new_int(screen->width));
      fl_value_set_string_take(result, "height", fl_value_new_int(screen->height));
      fl_value_set_string_take(result, "density", fl_value_new_float(1.0));
      fl_value_set_string_take(result, "scaledDensity", fl_value_new_float(1.0));
      fl_value_set_string_take(result, "densityDpi", fl_value_new_int(96));
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(result));
    } else {
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_null()));
    }
  }
  else if (strcmp(method, "tap") == 0) {
    int x = (int)get_double(args, "x", 0);
    int y = (int)get_double(args, "y", 0);
    int duration = get_int(args, "duration", 100);
    tap_at(self, x, y, duration);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "doubleTap") == 0) {
    int x = (int)get_double(args, "x", 0);
    int y = (int)get_double(args, "y", 0);
    tap_at(self, x, y, 50);
    std::this_thread::sleep_for(std::chrono::milliseconds(100));
    tap_at(self, x, y, 50);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "longPress") == 0) {
    int x = (int)get_double(args, "x", 0);
    int y = (int)get_double(args, "y", 0);
    int duration = get_int(args, "duration", 800);
    tap_at(self, x, y, duration);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "swipe") == 0 || strcmp(method, "drag") == 0) {
    int startX = (int)get_double(args, "startX", 0);
    int startY = (int)get_double(args, "startY", 0);
    int endX = (int)get_double(args, "endX", 0);
    int endY = (int)get_double(args, "endY", 0);
    int duration = get_int(args, "duration", 300);
    swipe(self, startX, startY, endX, endY, duration);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "scroll") == 0) {
    int startX = (int)get_double(args, "startX", 0);
    int startY = (int)get_double(args, "startY", 0);
    int endX = (int)get_double(args, "endX", 0);
    int endY = (int)get_double(args, "endY", 0);
    int deltaX = endX - startX;
    int deltaY = endY - startY;
    int amount = std::max(abs(deltaX), abs(deltaY));
    const gchar* direction = abs(deltaY) >= abs(deltaX)
        ? (deltaY < 0 ? "up" : "down")
        : (deltaX < 0 ? "left" : "right");
    scroll_mouse(self, startX, startY, amount, direction);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "swipeUp") == 0) {
    if (display) {
      Screen* screen = DefaultScreenOfDisplay(display);
      int startY = (int)get_double(args, "startY", screen->height * 0.75);
      int distance = (int)get_double(args, "distance", screen->height * 0.5);
      int duration = get_int(args, "duration", 300);
      swipe(self, screen->width / 2, startY, screen->width / 2, startY - distance, duration);
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "scrollUp") == 0) {
    if (display) {
      Screen* screen = DefaultScreenOfDisplay(display);
      int startY = (int)get_double(args, "startY", screen->height * 0.75);
      int distance = (int)get_double(args, "distance", screen->height * 0.5);
      scroll_mouse(self, screen->width / 2, startY, distance, "up");
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "swipeDown") == 0) {
    if (display) {
      Screen* screen = DefaultScreenOfDisplay(display);
      int startY = (int)get_double(args, "startY", screen->height * 0.25);
      int distance = (int)get_double(args, "distance", screen->height * 0.5);
      int duration = get_int(args, "duration", 300);
      swipe(self, screen->width / 2, startY, screen->width / 2, startY + distance, duration);
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "scrollDown") == 0) {
    if (display) {
      Screen* screen = DefaultScreenOfDisplay(display);
      int startY = (int)get_double(args, "startY", screen->height * 0.25);
      int distance = (int)get_double(args, "distance", screen->height * 0.5);
      scroll_mouse(self, screen->width / 2, startY, distance, "down");
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "swipeLeft") == 0) {
    if (display) {
      Screen* screen = DefaultScreenOfDisplay(display);
      int startX = (int)get_double(args, "startX", screen->width * 0.75);
      int distance = (int)get_double(args, "distance", screen->width * 0.5);
      int duration = get_int(args, "duration", 300);
      swipe(self, startX, screen->height / 2, startX - distance, screen->height / 2, duration);
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "scrollLeft") == 0) {
    if (display) {
      Screen* screen = DefaultScreenOfDisplay(display);
      int startX = (int)get_double(args, "startX", screen->width * 0.75);
      int distance = (int)get_double(args, "distance", screen->width * 0.5);
      scroll_mouse(self, startX, screen->height / 2, distance, "left");
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "swipeRight") == 0) {
    if (display) {
      Screen* screen = DefaultScreenOfDisplay(display);
      int startX = (int)get_double(args, "startX", screen->width * 0.25);
      int distance = (int)get_double(args, "distance", screen->width * 0.5);
      int duration = get_int(args, "duration", 300);
      swipe(self, startX, screen->height / 2, startX + distance, screen->height / 2, duration);
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "scrollRight") == 0) {
    if (display) {
      Screen* screen = DefaultScreenOfDisplay(display);
      int startX = (int)get_double(args, "startX", screen->width * 0.25);
      int distance = (int)get_double(args, "distance", screen->width * 0.5);
      scroll_mouse(self, startX, screen->height / 2, distance, "right");
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "fling") == 0) {
    int startX = (int)get_double(args, "startX", 0);
    int startY = (int)get_double(args, "startY", 0);
    int endX = (int)get_double(args, "endX", 0);
    int endY = (int)get_double(args, "endY", 0);
    swipe(self, startX, startY, endX, endY, 100);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "dragAndDrop") == 0) {
    int startX = (int)get_double(args, "startX", 0);
    int startY = (int)get_double(args, "startY", 0);
    int endX = (int)get_double(args, "endX", 0);
    int endY = (int)get_double(args, "endY", 0);
    int dragDuration = get_int(args, "dragDuration", 500);
    swipe(self, startX, startY, endX, endY, dragDuration);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "threeFingerSwipe") == 0) {
    const gchar* direction = get_string(args, "direction");
    if (display) {
      if (strcmp(direction, "up") == 0 || strcmp(direction, "down") == 0) {
        press_key(self, XKeysymToKeycode(display, XK_Super_L));
      } else if (strcmp(direction, "left") == 0) {
        press_key_combo(self, {XK_Control_L, XK_Alt_L}, XK_Left);
      } else if (strcmp(direction, "right") == 0) {
        press_key_combo(self, {XK_Control_L, XK_Alt_L}, XK_Right);
      }
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pinch") == 0 || strcmp(method, "zoom") == 0 ||
           strcmp(method, "twoFingerSwipe") == 0 || strcmp(method, "twoFingerTap") == 0 ||
           strcmp(method, "fourFingerSwipe") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressBack") == 0) {
    if (display) press_key_combo(self, {XK_Alt_L}, XK_Left);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressHome") == 0) {
    if (display) press_key(self, XKeysymToKeycode(display, XK_Super_L));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressRecents") == 0) {
    if (display) press_key_with_mod(self, XKeysymToKeycode(display, XK_Tab), XKeysymToKeycode(display, XK_Alt_L));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "showWorkspaces") == 0) {
    if (display) press_key(self, XKeysymToKeycode(display, XK_Super_L));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "switchWorkspaceLeft") == 0) {
    if (display) press_key_combo(self, {XK_Control_L, XK_Alt_L}, XK_Left);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "switchWorkspaceRight") == 0) {
    if (display) press_key_combo(self, {XK_Control_L, XK_Alt_L}, XK_Right);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressNotifications") == 0) {
    response = FL_METHOD_RESPONSE(
        fl_method_error_response_new(
            "UNSUPPORTED_ACTION",
            "pressNotifications is not supported on Linux desktop generically.",
            nullptr));
  }
  else if (strcmp(method, "pressQuickSettings") == 0) {
    response = FL_METHOD_RESPONSE(
        fl_method_error_response_new(
            "UNSUPPORTED_ACTION",
            "pressQuickSettings is not supported on Linux desktop generically.",
            nullptr));
  }
  else if (strcmp(method, "pressPowerDialog") == 0) {
    response = FL_METHOD_RESPONSE(
        fl_method_error_response_new(
            "UNSUPPORTED_ACTION",
            "pressPowerDialog is not supported on Linux desktop generically.",
            nullptr));
  }
  else if (strcmp(method, "pressEnter") == 0) {
    if (display) press_key(self, XKeysymToKeycode(display, XK_Return));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressTab") == 0) {
    if (display) press_key(self, XKeysymToKeycode(display, XK_Tab));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressEscape") == 0) {
    if (display) press_key(self, XKeysymToKeycode(display, XK_Escape));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressDelete") == 0) {
    if (display) press_key(self, XKeysymToKeycode(display, XK_BackSpace));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressVolumeUp") == 0) {
    if (display) press_key(self, XKeysymToKeycode(display, XF86XK_AudioRaiseVolume));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressVolumeDown") == 0) {
    if (display) press_key(self, XKeysymToKeycode(display, XF86XK_AudioLowerVolume));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressBrightnessUp") == 0) {
    if (display) press_key(self, XKeysymToKeycode(display, XF86XK_MonBrightnessUp));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pressBrightnessDown") == 0) {
    if (display) press_key(self, XKeysymToKeycode(display, XF86XK_MonBrightnessDown));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "inputText") == 0) {
    const gchar* text = get_string(args, "text");
    input_text(self, text);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "pasteText") == 0) {
    if (display) {
      press_key_with_mod(self, XKeysymToKeycode(display, XK_v), XKeysymToKeycode(display, XK_Control_L));
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "clearText") == 0) {
    if (display) {
      press_key_with_mod(self, XKeysymToKeycode(display, XK_a), XKeysymToKeycode(display, XK_Control_L));
      std::this_thread::sleep_for(std::chrono::milliseconds(50));
      press_key(self, XKeysymToKeycode(display, XK_BackSpace));
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "getRootInActiveWindow") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_null()));
  }
  else if (strcmp(method, "clickNodeById") == 0 || strcmp(method, "clickNodeByText") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  }
  else if (strcmp(method, "findNodesByText") == 0 || strcmp(method, "findNodesById") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_list()));
  }
  else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }

  fl_method_call_respond(method_call, response, nullptr);
#else
  g_autoptr(FlMethodResponse) response = nullptr;
  const gchar* method = fl_method_call_get_name(method_call);

  if (strcmp(method, "isServiceRunning") == 0 ||
      strcmp(method, "isPermissionGranted") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(false)));
  } else if (strcmp(method, "openAccessibilitySettings") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(true)));
  } else if (strcmp(method, "getScreenSize") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_null()));
  } else if (strcmp(method, "getRootInActiveWindow") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_null()));
  } else if (strcmp(method, "findNodesByText") == 0 ||
             strcmp(method, "findNodesById") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_list()));
  } else {
    response = FL_METHOD_RESPONSE(
        fl_method_error_response_new(
            "X11_UNAVAILABLE",
            "ControlKit Linux desktop actions require X11 development libraries.",
            nullptr));
  }

  fl_method_call_respond(method_call, response, nullptr);
#endif
}

static void controlkit_plugin_dispose(GObject* object) {
  ControlKitPlugin* self = CONTROLKIT_PLUGIN(object);
#if CONTROLKIT_HAS_X11
  if (self->x_display) {
    XCloseDisplay(self->x_display);
    self->x_display = nullptr;
  }
#endif
  g_clear_object(&self->method_channel);
  g_clear_object(&self->event_channel);
  G_OBJECT_CLASS(controlkit_plugin_parent_class)->dispose(object);
}

static void controlkit_plugin_class_init(ControlKitPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = controlkit_plugin_dispose;
}

static void controlkit_plugin_init(ControlKitPlugin* self) {
  self->x_display = nullptr;
}

static void method_call_cb(FlMethodChannel* channel, FlMethodCall* method_call,
                           gpointer user_data) {
  ControlKitPlugin* plugin = CONTROLKIT_PLUGIN(user_data);
  controlkit_plugin_handle_method_call(plugin, method_call);
}

static FlMethodErrorResponse* listen_cb(FlEventChannel* channel,
                                        FlValue* arguments,
                                        gpointer user_data) {
  g_autoptr(FlValue) event = fl_value_new_map();
  fl_value_set_string_take(event, "event", fl_value_new_string("onServiceConnected"));

  g_autoptr(GError) error = nullptr;
  if (!fl_event_channel_send(channel, event, nullptr, &error)) {
    return fl_method_error_response_new(
        "EVENT_SEND_FAILED",
        error != nullptr ? error->message : "Failed to send event",
        nullptr);
  }

  return nullptr;
}

static FlMethodErrorResponse* cancel_cb(FlEventChannel* channel,
                                        FlValue* arguments,
                                        gpointer user_data) {
  return nullptr;
}

void control_kit_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  ControlKitPlugin* plugin = CONTROLKIT_PLUGIN(
      g_object_new(controlkit_plugin_get_type(), nullptr));

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  
  plugin->method_channel = fl_method_channel_new(
      fl_plugin_registrar_get_messenger(registrar),
      "com.januscaler.controlkit",
      FL_METHOD_CODEC(codec));
  
  g_autoptr(FlStandardMethodCodec) event_codec = fl_standard_method_codec_new();
  plugin->event_channel = fl_event_channel_new(
      fl_plugin_registrar_get_messenger(registrar),
      "com.januscaler.controlkit/events",
      FL_METHOD_CODEC(event_codec));
  
  fl_method_channel_set_method_call_handler(plugin->method_channel, method_call_cb,
                                            g_object_ref(plugin),
                                            g_object_unref);
  
  fl_event_channel_set_stream_handlers(plugin->event_channel,
                                        listen_cb, cancel_cb,
                                        g_object_ref(plugin),
                                        g_object_unref);

  g_object_unref(plugin);
}

void controlkit_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  control_kit_plugin_register_with_registrar(registrar);
}
