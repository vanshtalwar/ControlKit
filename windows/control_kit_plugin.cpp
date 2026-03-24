#include "control_kit_plugin.h"

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>
#include <flutter/event_channel.h>
#include <flutter/event_stream_handler_functions.h>

#include <windows.h>
#include <physicalmonitorenumerationapi.h>
#include <highlevelmonitorconfigurationapi.h>
#include <algorithm>
#include <string>
#include <sstream>
#include <thread>
#include <chrono>
#include <vector>

namespace controlkit {

namespace {

struct BrightnessUpdateContext {
  int delta;
  bool updated;
};

BOOL CALLBACK AdjustBrightnessCallback(HMONITOR monitor,
                                       HDC,
                                       LPRECT,
                                       LPARAM data) {
  auto* context = reinterpret_cast<BrightnessUpdateContext*>(data);
  DWORD physical_monitor_count = 0;
  if (!GetNumberOfPhysicalMonitorsFromHMONITOR(
          monitor, &physical_monitor_count) ||
      physical_monitor_count == 0) {
    return TRUE;
  }

  std::vector<PHYSICAL_MONITOR> physical_monitors(physical_monitor_count);
  if (!GetPhysicalMonitorsFromHMONITOR(
          monitor, physical_monitor_count, physical_monitors.data())) {
    return TRUE;
  }

  for (const auto& physical_monitor : physical_monitors) {
    DWORD minimum = 0;
    DWORD current = 0;
    DWORD maximum = 0;
    if (GetMonitorBrightness(
            physical_monitor.hPhysicalMonitor, &minimum, &current, &maximum)) {
      long target = static_cast<long>(current) + context->delta;
      if (target < static_cast<long>(minimum)) {
        target = static_cast<long>(minimum);
      }
      if (target > static_cast<long>(maximum)) {
        target = static_cast<long>(maximum);
      }
      if (SetMonitorBrightness(
              physical_monitor.hPhysicalMonitor, static_cast<DWORD>(target))) {
        context->updated = true;
      }
    }
  }

  DestroyPhysicalMonitors(
      physical_monitor_count, physical_monitors.data());
  return TRUE;
}

}  // namespace

void ControlKitPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows *registrar) {
  auto channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          registrar->messenger(), "com.januscaler.controlkit",
          &flutter::StandardMethodCodec::GetInstance());

  auto event_channel =
      std::make_unique<flutter::EventChannel<flutter::EncodableValue>>(
          registrar->messenger(), "com.januscaler.controlkit/events",
          &flutter::StandardMethodCodec::GetInstance());

  auto plugin = std::make_unique<ControlKitPlugin>();

  channel->SetMethodCallHandler(
      [plugin_pointer = plugin.get()](const auto &call, auto result) {
        plugin_pointer->HandleMethodCall(call, std::move(result));
      });

  auto handler = std::make_unique<StreamHandler>();
  event_channel->SetStreamHandler(std::move(handler));

  registrar->AddPlugin(std::move(plugin));
}

ControlKitPlugin::ControlKitPlugin() {}

ControlKitPlugin::~ControlKitPlugin() {}

std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>> StreamHandler::OnListenInternal(
    const flutter::EncodableValue* arguments,
    std::unique_ptr<flutter::EventSink<flutter::EncodableValue>>&& events) {
  events->Success(flutter::EncodableValue(flutter::EncodableMap{
    {flutter::EncodableValue("event"), flutter::EncodableValue("onServiceConnected")}
  }));
  return nullptr;
}

std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>> StreamHandler::OnCancelInternal(
    const flutter::EncodableValue* arguments) {
  return nullptr;
}

int ControlKitPlugin::ScaleX(int x) {
  return static_cast<int>(x * 65535.0 / GetSystemMetrics(SM_CXSCREEN));
}

int ControlKitPlugin::ScaleY(int y) {
  return static_cast<int>(y * 65535.0 / GetSystemMetrics(SM_CYSCREEN));
}

void ControlKitPlugin::MoveMouse(int x, int y) {
  INPUT input = {0};
  input.type = INPUT_MOUSE;
  input.mi.dx = ScaleX(x);
  input.mi.dy = ScaleY(y);
  input.mi.dwFlags = MOUSEEVENTF_MOVE | MOUSEEVENTF_ABSOLUTE;
  SendInput(1, &input, sizeof(INPUT));
}

void ControlKitPlugin::LeftClick(int x, int y, int duration) {
  MoveMouse(x, y);
  
  INPUT inputs[2] = {};
  inputs[0].type = INPUT_MOUSE;
  inputs[0].mi.dwFlags = MOUSEEVENTF_LEFTDOWN;
  
  inputs[1].type = INPUT_MOUSE;
  inputs[1].mi.dwFlags = MOUSEEVENTF_LEFTUP;
  
  SendInput(1, &inputs[0], sizeof(INPUT));
  std::this_thread::sleep_for(std::chrono::milliseconds(duration));
  SendInput(1, &inputs[1], sizeof(INPUT));
}

void ControlKitPlugin::RightClick(int x, int y, int duration) {
  MoveMouse(x, y);
  
  INPUT inputs[2] = {};
  inputs[0].type = INPUT_MOUSE;
  inputs[0].mi.dwFlags = MOUSEEVENTF_RIGHTDOWN;
  
  inputs[1].type = INPUT_MOUSE;
  inputs[1].mi.dwFlags = MOUSEEVENTF_RIGHTUP;
  
  SendInput(1, &inputs[0], sizeof(INPUT));
  std::this_thread::sleep_for(std::chrono::milliseconds(duration));
  SendInput(1, &inputs[1], sizeof(INPUT));
}

void ControlKitPlugin::DoubleClick(int x, int y) {
  LeftClick(x, y, 50);
  std::this_thread::sleep_for(std::chrono::milliseconds(100));
  LeftClick(x, y, 50);
}

void ControlKitPlugin::LongPress(int x, int y, int duration) {
  LeftClick(x, y, duration);
}

void ControlKitPlugin::Swipe(int startX, int startY, int endX, int endY, int duration) {
  const int steps = 20;
  const int stepDelay = duration / steps;
  
  double dx = static_cast<double>(endX - startX) / steps;
  double dy = static_cast<double>(endY - startY) / steps;
  
  INPUT down = {0};
  down.type = INPUT_MOUSE;
  down.mi.dx = ScaleX(startX);
  down.mi.dy = ScaleY(startY);
  down.mi.dwFlags = MOUSEEVENTF_MOVE | MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_LEFTDOWN;
  SendInput(1, &down, sizeof(INPUT));
  
  for (int i = 1; i <= steps; i++) {
    int x = static_cast<int>(startX + dx * i);
    int y = static_cast<int>(startY + dy * i);
    
    INPUT move = {0};
    move.type = INPUT_MOUSE;
    move.mi.dx = ScaleX(x);
    move.mi.dy = ScaleY(y);
    move.mi.dwFlags = MOUSEEVENTF_MOVE | MOUSEEVENTF_ABSOLUTE;
    SendInput(1, &move, sizeof(INPUT));
    
    std::this_thread::sleep_for(std::chrono::milliseconds(stepDelay));
  }
  
  INPUT up = {0};
  up.type = INPUT_MOUSE;
  up.mi.dwFlags = MOUSEEVENTF_LEFTUP;
  SendInput(1, &up, sizeof(INPUT));
}

void ControlKitPlugin::Scroll(int x, int y, int amount, const std::string& direction) {
  MoveMouse(x, y);
  
  INPUT input = {0};
  input.type = INPUT_MOUSE;
  input.mi.dwFlags = direction == "left" || direction == "right"
                         ? MOUSEEVENTF_HWHEEL
                         : MOUSEEVENTF_WHEEL;
  
  if (direction == "up") {
    input.mi.mouseData = static_cast<DWORD>(amount * WHEEL_DELTA / 100);
  } else if (direction == "left") {
    input.mi.mouseData = static_cast<DWORD>(-amount * WHEEL_DELTA / 100);
  } else if (direction == "right") {
    input.mi.mouseData = static_cast<DWORD>(amount * WHEEL_DELTA / 100);
  } else {
    input.mi.mouseData = static_cast<DWORD>(-amount * WHEEL_DELTA / 100);
  }
  
  SendInput(1, &input, sizeof(INPUT));
}

void ControlKitPlugin::PressKey(int key, bool extended) {
  INPUT inputs[2] = {};
  
  inputs[0].type = INPUT_KEYBOARD;
  inputs[0].ki.wVk = static_cast<WORD>(key);
  if (extended) {
    inputs[0].ki.dwFlags = KEYEVENTF_EXTENDEDKEY;
  }
  
  inputs[1].type = INPUT_KEYBOARD;
  inputs[1].ki.wVk = static_cast<WORD>(key);
  inputs[1].ki.dwFlags = KEYEVENTF_KEYUP | (extended ? KEYEVENTF_EXTENDEDKEY : 0);
  
  SendInput(2, inputs, sizeof(INPUT));
}

void ControlKitPlugin::PressKeyChord(const std::vector<int>& modifiers,
                                    int key,
                                    bool extended) {
  std::vector<INPUT> inputs;
  inputs.reserve((modifiers.size() * 2) + 2);

  auto append_input = [&](int current_key, DWORD flags) {
    INPUT input = {0};
    input.type = INPUT_KEYBOARD;
    input.ki.wVk = static_cast<WORD>(current_key);
    input.ki.dwFlags = flags;
    inputs.push_back(input);
  };

  for (int modifier : modifiers) {
    append_input(modifier, 0);
  }

  append_input(key, extended ? KEYEVENTF_EXTENDEDKEY : 0);
  append_input(
      key, KEYEVENTF_KEYUP | (extended ? KEYEVENTF_EXTENDEDKEY : 0));

  for (auto it = modifiers.rbegin(); it != modifiers.rend(); ++it) {
    append_input(*it, KEYEVENTF_KEYUP);
  }

  if (!inputs.empty()) {
    SendInput(static_cast<UINT>(inputs.size()), inputs.data(), sizeof(INPUT));
  }
}

void ControlKitPlugin::InputText(const std::string& text) {
  std::vector<INPUT> inputs;
  
  for (char c : text) {
    SHORT vk = VkKeyScanA(c);
    if (vk == -1) continue;
    
    bool shift = (vk & 0x100) != 0;
    WORD keyCode = vk & 0xFF;
    
    if (shift) {
      INPUT shiftDown = {0};
      shiftDown.type = INPUT_KEYBOARD;
      shiftDown.ki.wVk = VK_SHIFT;
      inputs.push_back(shiftDown);
    }
    
    INPUT keyDown = {0};
    keyDown.type = INPUT_KEYBOARD;
    keyDown.ki.wVk = keyCode;
    inputs.push_back(keyDown);
    
    INPUT keyUp = {0};
    keyUp.type = INPUT_KEYBOARD;
    keyUp.ki.wVk = keyCode;
    keyUp.ki.dwFlags = KEYEVENTF_KEYUP;
    inputs.push_back(keyUp);
    
    if (shift) {
      INPUT shiftUp = {0};
      shiftUp.type = INPUT_KEYBOARD;
      shiftUp.ki.wVk = VK_SHIFT;
      shiftUp.ki.dwFlags = KEYEVENTF_KEYUP;
      inputs.push_back(shiftUp);
    }
  }
  
  if (!inputs.empty()) {
    SendInput(static_cast<UINT>(inputs.size()), inputs.data(), sizeof(INPUT));
  }
}

bool ControlKitPlugin::AdjustBrightness(int delta) {
  BrightnessUpdateContext context{delta, false};
  EnumDisplayMonitors(
      nullptr,
      nullptr,
      AdjustBrightnessCallback,
      reinterpret_cast<LPARAM>(&context));
  return context.updated;
}

flutter::EncodableValue ControlKitPlugin::GetScreenSize() {
  int width = GetSystemMetrics(SM_CXSCREEN);
  int height = GetSystemMetrics(SM_CYSCREEN);
  HDC hdc = GetDC(NULL);
  int dpi = GetDeviceCaps(hdc, LOGPIXELSX);
  ReleaseDC(NULL, hdc);
  
  double density = dpi / 96.0;
  
  flutter::EncodableMap result;
  result[flutter::EncodableValue("width")] = flutter::EncodableValue(width);
  result[flutter::EncodableValue("height")] = flutter::EncodableValue(height);
  result[flutter::EncodableValue("density")] = flutter::EncodableValue(density);
  result[flutter::EncodableValue("scaledDensity")] = flutter::EncodableValue(density);
  result[flutter::EncodableValue("densityDpi")] = flutter::EncodableValue(dpi);
  
  return flutter::EncodableValue(result);
}

void ControlKitPlugin::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue> &method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  
  const auto* arguments = std::get_if<flutter::EncodableMap>(method_call.arguments());
  
  auto getString = [&](const char* key) -> std::string {
    if (!arguments) return "";
    auto it = arguments->find(flutter::EncodableValue(key));
    if (it != arguments->end() && std::holds_alternative<std::string>(it->second)) {
      return std::get<std::string>(it->second);
    }
    return "";
  };
  
  auto getInt = [&](const char* key, int defaultVal = 0) -> int {
    if (!arguments) return defaultVal;
    auto it = arguments->find(flutter::EncodableValue(key));
    if (it != arguments->end()) {
      if (std::holds_alternative<int>(it->second)) {
        return std::get<int>(it->second);
      } else if (std::holds_alternative<int64_t>(it->second)) {
        return static_cast<int>(std::get<int64_t>(it->second));
      } else if (std::holds_alternative<double>(it->second)) {
        return static_cast<int>(std::get<double>(it->second));
      }
    }
    return defaultVal;
  };
  
  auto getDouble = [&](const char* key, double defaultVal = 0.0) -> double {
    if (!arguments) return defaultVal;
    auto it = arguments->find(flutter::EncodableValue(key));
    if (it != arguments->end()) {
      if (std::holds_alternative<double>(it->second)) {
        return std::get<double>(it->second);
      } else if (std::holds_alternative<int>(it->second)) {
        return static_cast<double>(std::get<int>(it->second));
      } else if (std::holds_alternative<int64_t>(it->second)) {
        return static_cast<double>(std::get<int64_t>(it->second));
      }
    }
    return defaultVal;
  };
  
  const std::string& method = method_call.method_name();
  
  if (method == "isServiceRunning") {
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "isPermissionGranted") {
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "openAccessibilitySettings") {
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "getScreenSize") {
    result->Success(GetScreenSize());
  }
  else if (method == "tap") {
    double x = getDouble("x");
    double y = getDouble("y");
    int duration = getInt("duration", 100);
    LeftClick(static_cast<int>(x), static_cast<int>(y), duration);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "doubleTap") {
    double x = getDouble("x");
    double y = getDouble("y");
    DoubleClick(static_cast<int>(x), static_cast<int>(y));
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "longPress") {
    double x = getDouble("x");
    double y = getDouble("y");
    int duration = getInt("duration", 800);
    LongPress(static_cast<int>(x), static_cast<int>(y), duration);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "swipe" || method == "drag") {
    double startX = getDouble("startX");
    double startY = getDouble("startY");
    double endX = getDouble("endX");
    double endY = getDouble("endY");
    int duration = getInt("duration", 300);
    Swipe(static_cast<int>(startX), static_cast<int>(startY),
          static_cast<int>(endX), static_cast<int>(endY), duration);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "scroll") {
    int startX = getInt("startX");
    int startY = getInt("startY");
    int endX = getInt("endX");
    int endY = getInt("endY");
    int amount = std::max(abs(endX - startX), abs(endY - startY));
    std::string direction =
        abs(endY - startY) >= abs(endX - startX)
            ? (endY < startY ? "up" : "down")
            : (endX < startX ? "left" : "right");
    Scroll(startX, startY, amount, direction);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "swipeUp" || method == "scrollUp") {
    int screenH = GetSystemMetrics(SM_CYSCREEN);
    int screenW = GetSystemMetrics(SM_CXSCREEN);
    double startY = getDouble("startY", screenH * 0.75);
    double distance = getDouble("distance", screenH * 0.5);
    int duration = getInt("duration", 300);
    if (method == "scrollUp") {
      Scroll(screenW / 2, static_cast<int>(startY), static_cast<int>(distance), "up");
    } else {
      Swipe(screenW / 2, static_cast<int>(startY),
            screenW / 2, static_cast<int>(startY - distance), duration);
    }
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "swipeDown" || method == "scrollDown") {
    int screenH = GetSystemMetrics(SM_CYSCREEN);
    int screenW = GetSystemMetrics(SM_CXSCREEN);
    double startY = getDouble("startY", screenH * 0.25);
    double distance = getDouble("distance", screenH * 0.5);
    int duration = getInt("duration", 300);
    if (method == "scrollDown") {
      Scroll(screenW / 2, static_cast<int>(startY), static_cast<int>(distance), "down");
    } else {
      Swipe(screenW / 2, static_cast<int>(startY),
            screenW / 2, static_cast<int>(startY + distance), duration);
    }
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "swipeLeft" || method == "scrollLeft") {
    int screenH = GetSystemMetrics(SM_CYSCREEN);
    int screenW = GetSystemMetrics(SM_CXSCREEN);
    double startX = getDouble("startX", screenW * 0.75);
    double distance = getDouble("distance", screenW * 0.5);
    int duration = getInt("duration", 300);
    if (method == "scrollLeft") {
      Scroll(static_cast<int>(startX), screenH / 2, static_cast<int>(distance), "left");
    } else {
      Swipe(static_cast<int>(startX), screenH / 2,
            static_cast<int>(startX - distance), screenH / 2, duration);
    }
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "swipeRight" || method == "scrollRight") {
    int screenH = GetSystemMetrics(SM_CYSCREEN);
    int screenW = GetSystemMetrics(SM_CXSCREEN);
    double startX = getDouble("startX", screenW * 0.25);
    double distance = getDouble("distance", screenW * 0.5);
    int duration = getInt("duration", 300);
    if (method == "scrollRight") {
      Scroll(static_cast<int>(startX), screenH / 2, static_cast<int>(distance), "right");
    } else {
      Swipe(static_cast<int>(startX), screenH / 2,
            static_cast<int>(startX + distance), screenH / 2, duration);
    }
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "fling") {
    double startX = getDouble("startX");
    double startY = getDouble("startY");
    double endX = getDouble("endX");
    double endY = getDouble("endY");
    Swipe(static_cast<int>(startX), static_cast<int>(startY),
          static_cast<int>(endX), static_cast<int>(endY), 100);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pinch") {
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "zoom") {
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "twoFingerSwipe" || method == "twoFingerTap") {
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "threeFingerSwipe") {
    std::string direction = getString("direction");
    if (direction == "up" || direction == "down") {
      PressKeyChord({VK_LWIN}, VK_TAB, false);
    } else if (direction == "left") {
      PressKeyChord({VK_CONTROL, VK_LWIN}, VK_LEFT, true);
    } else if (direction == "right") {
      PressKeyChord({VK_CONTROL, VK_LWIN}, VK_RIGHT, true);
    }
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "fourFingerSwipe") {
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "dragAndDrop") {
    double startX = getDouble("startX");
    double startY = getDouble("startY");
    double endX = getDouble("endX");
    double endY = getDouble("endY");
    int dragDuration = getInt("dragDuration", 500);
    Swipe(static_cast<int>(startX), static_cast<int>(startY),
          static_cast<int>(endX), static_cast<int>(endY), dragDuration);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressBack") {
    PressKey(VK_BROWSER_BACK, false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressHome") {
    PressKey(VK_LWIN, false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressRecents") {
    PressKeyChord({VK_LWIN}, VK_TAB, false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "showWorkspaces") {
    PressKeyChord({VK_LWIN}, VK_TAB, false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "switchWorkspaceLeft") {
    PressKeyChord({VK_CONTROL, VK_LWIN}, VK_LEFT, true);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "switchWorkspaceRight") {
    PressKeyChord({VK_CONTROL, VK_LWIN}, VK_RIGHT, true);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressNotifications") {
    PressKeyChord({VK_LWIN}, 'N', false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressQuickSettings") {
    PressKeyChord({VK_LWIN}, 'A', false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressPowerDialog") {
    result->Error(
        "UNSUPPORTED_ACTION",
        "pressPowerDialog is not safely supported on Windows desktop.");
  }
  else if (method == "pressEnter") {
    PressKey(VK_RETURN, false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressTab") {
    PressKey(VK_TAB, false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressEscape") {
    PressKey(VK_ESCAPE, false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressDelete") {
    PressKey(VK_BACK, false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressVolumeUp") {
    PressKey(VK_VOLUME_UP, true);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressVolumeDown") {
    PressKey(VK_VOLUME_DOWN, true);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pressBrightnessUp") {
    if (AdjustBrightness(10)) {
      result->Success(flutter::EncodableValue(true));
    } else {
      result->Error(
          "UNAVAILABLE",
          "Brightness control is unavailable for the current monitor configuration.");
    }
  }
  else if (method == "pressBrightnessDown") {
    if (AdjustBrightness(-10)) {
      result->Success(flutter::EncodableValue(true));
    } else {
      result->Error(
          "UNAVAILABLE",
          "Brightness control is unavailable for the current monitor configuration.");
    }
  }
  else if (method == "inputText") {
    std::string text = getString("text");
    InputText(text);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "pasteText") {
    PressKeyChord({VK_CONTROL}, 'V', false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "clearText") {
    PressKeyChord({VK_CONTROL}, 'A', false);
    PressKey(VK_BACK, false);
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "getRootInActiveWindow") {
    result->Success(flutter::EncodableValue());
  }
  else if (method == "clickNodeById" || method == "clickNodeByText") {
    result->Success(flutter::EncodableValue(true));
  }
  else if (method == "findNodesByText" || method == "findNodesById") {
    result->Success(flutter::EncodableValue(flutter::EncodableList()));
  }
  else {
    result->NotImplemented();
  }
}

}  // namespace controlkit
