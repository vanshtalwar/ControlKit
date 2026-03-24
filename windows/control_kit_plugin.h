#ifndef FLUTTER_PLUGIN_CONTROLKIT_PLUGIN_H_
#define FLUTTER_PLUGIN_CONTROLKIT_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/event_channel.h>
#include <flutter/event_stream_handler.h>

#include <memory>

namespace controlkit {

class ControlKitPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);

  ControlKitPlugin();

  virtual ~ControlKitPlugin();

  ControlKitPlugin(const ControlKitPlugin&) = delete;
  ControlKitPlugin& operator=(const ControlKitPlugin&) = delete;

  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue> &method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

 private:
  void MoveMouse(int x, int y);
  void LeftClick(int x, int y, int duration);
  void RightClick(int x, int y, int duration);
  void DoubleClick(int x, int y);
  void LongPress(int x, int y, int duration);
  void Swipe(int startX, int startY, int endX, int endY, int duration);
  void Scroll(int x, int y, int amount, const std::string& direction);
  void PressKey(int key, bool extended);
  void PressKeyChord(const std::vector<int>& modifiers, int key, bool extended);
  void InputText(const std::string& text);
  bool AdjustBrightness(int delta);
  flutter::EncodableValue GetScreenSize();
  int ScaleX(int x);
  int ScaleY(int y);
};

class StreamHandler : public flutter::StreamHandler<flutter::EncodableValue> {
 public:
  StreamHandler() {}
  virtual ~StreamHandler() {}

 protected:
  std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>> OnListenInternal(
      const flutter::EncodableValue* arguments,
      std::unique_ptr<flutter::EventSink<flutter::EncodableValue>>&& events) override;

  std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>> OnCancelInternal(
      const flutter::EncodableValue* arguments) override;
};

}  // namespace controlkit

#endif  // FLUTTER_PLUGIN_CONTROLKIT_PLUGIN_H_
