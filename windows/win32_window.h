#ifndef WIN32_WINDOW_H_
#define WIN32_WINDOW_H_

#include <windows.h>

#include <functional>
#include <memory>
#include <string>

class Win32Window {
 public:
  using Pointer = std::unique_ptr<Win32Window>;
  using Deleter = void (*)(Win32Window*);

  static Win32Window* CreateAndShow(const std::string& title,
                                     const Point& origin,
                                     const Size& size);

  HWND GetHandle();

  void SetQuitOnClose(bool quit_on_close);

  void SetTitle(const std::string& title);

 protected:
  // Registers a window class for use by a Flutter window.
  static bool RegisterClass(const wchar_t* class_name);

  static LRESULT CALLBACK WndProc(HWND const window,
                                  UINT const message,
                                  WPARAM const wparam,
                                  LPARAM const lparam);

  explicit Win32Window();

  virtual ~Win32Window();

  virtual LRESULT MessageHandler(HWND window,
                                  UINT const message,
                                  WPARAM const wparam,
                                  LPARAM const lparam) = 0;

  bool setting_focus_ = false;
  bool quit_on_close_ = false;

  HWND window_handle_ = nullptr;
};

#endif  // WIN32_WINDOW_H_
