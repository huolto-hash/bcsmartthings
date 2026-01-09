#include "win32_window.h"

#include <dwmapi.h>
#include <flutter_window.h>

Win32Window::Win32Window() {}

Win32Window::~Win32Window() {}

static bool RegisterClass(const wchar_t* class_name) {
  WNDCLASSEXW window_class = {};
  window_class.cbSize = sizeof(WNDCLASSEX);
  window_class.style = CS_HREDRAW | CS_VREDRAW;
  window_class.lpfnWndProc = WndProc;
  window_class.cbClsExtra = 0;
  window_class.cbWndExtra = 0;
  window_class.hInstance = GetModuleHandle(nullptr);
  window_class.hIcon = LoadIcon(window_class.hInstance, IDI_APPLICATION);
  window_class.hCursor = LoadCursor(nullptr, IDC_ARROW);
  window_class.hbrBackground = 0;
  window_class.lpszMenuName = nullptr;
  window_class.lpszClassName = class_name;
  window_class.hIconSm = LoadIcon(window_class.hInstance, IDI_APPLICATION);

  return RegisterClassExW(&window_class) != 0;
}

static bool CreateAndShow(const std::string& title, const Point& origin,
                          const Size& size) {
  WNDCLASSEXW class_name = L"FLUTTER_RUNNER_WIN32_WINDOW";
  class_name.cbSize = sizeof(WNDCLASSEX);
  class_name.style = CS_HREDRAW | CS_VREDRAW;
  class_name.lpfnWndProc = WndProc;
  class_name.cbClsExtra = 0;
  class_name.cbWndExtra = 0;
  class_name.hInstance = GetModuleHandle(nullptr);
  class_name.hIcon = LoadIcon(window_class.hInstance, IDI_APPLICATION);
  class_name.hCursor = LoadCursor(nullptr, IDC_ARROW);
  class_name.hbrBackground = 0;
  class_name.lpszMenuName = nullptr;
  class_name.lpszClassName = L"FLUTTER_RUNNER_WIN32_WINDOW";
  class_name.hIconSm = LoadIcon(window_class.hInstance, IDI_APPLICATION);

  if (!RegisterClass(&class_name.lpszClassName)) {
    return false;
  }

  HWND window = CreateWindow(
      class_name.lpszClassName, L"BC Smart Things", WS_OVERLAPPEDWINDOW,
      CW_USEDEFAULT, CW_USEDEFAULT, 1280, 720, nullptr, nullptr,
      GetModuleHandle(nullptr), nullptr);

  if (window == nullptr) {
    return false;
  }

  return ShowWindow(window, SW_SHOWDEFAULT);
}

Win32Window* Win32Window::CreateAndShow(const std::string& title,
                                        const Point& origin,
                                        const Size& size) {
  Win32Window* window = new Win32Window();
  if (!window->CreateAndShow(title, origin, size)) {
    delete window;
    return nullptr;
  }
  return window;
}

bool Win32Window::CreateAndShow(const std::string& title, const Point& origin,
                                const Size& size) {
  Destroy();
  const wchar_t* window_class = L"FLUTTER_RUNNER_WIN32_WINDOW";
  if (!RegisterClass(window_class)) {
    return false;
  }

  window_handle_ = CreateWindow(
      window_class, L"BC Smart Things", WS_OVERLAPPEDWINDOW,
      CW_USEDEFAULT, CW_USEDEFAULT, size.width, size.height, nullptr,
      nullptr, GetModuleHandle(nullptr), this);

  if (window_handle_ == nullptr) {
    return false;
  }

  return true;
}

HWND Win32Window::GetHandle() { return window_handle_; }

void Win32Window::SetQuitOnClose(bool quit_on_close) {
  quit_on_close_ = quit_on_close;
}

void Win32Window::SetTitle(const std::string& title) {
  std::wstring w_title = std::wstring(title.begin(), title.end());
  SetWindowTextW(window_handle_, w_title.c_str());
}

LRESULT CALLBACK WndProc(HWND const window, UINT const message,
                         WPARAM const wparam, LPARAM const lparam) noexcept {
  if (message == WM_NCCREATE) {
    auto window_struct = reinterpret_cast<CREATESTRUCT*>(lparam);
    SetWindowLongPtr(window, GWLP_USERDATA,
                     reinterpret_cast<LONG_PTR>(window_struct->lpCreateParams));
    auto that = static_cast<Win32Window*>(window_struct->lpCreateParams);
    that->window_handle_ = window;
  } else if (Win32Window* that = GetThisFromHandle(window)) {
    return that->MessageHandler(window, message, wparam, lparam);
  }

  return DefWindowProc(window, message, wparam, lparam);
}
