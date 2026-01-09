#ifndef FLUTTER_WINDOW_H_
#define FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>

#include <memory>

#include "win32_window.h"

class FlutterWindow : public Win32Window {
 public:
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  Win32Window::MessageHandler GetMessageHandler() override;

 private:
  flutter::FlutterViewController flutter_controller_;
};

#endif  // FLUTTER_WINDOW_H_
