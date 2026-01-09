cmake_minimum_required(VERSION 3.15)
project(bc_smart_things LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Apply Flutter's standard settings
apply_standard_settings(${BINARY_NAME})

# Configure the Flutter library and plugins
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
include(${FLUTTER_MANAGED_DIR}/generated_plugins.cmake)

add_executable(${BINARY_NAME}
  WIN32
  "main.cpp"
  "flutter_window.cpp"
  "win32_window.cpp"
  "win32_window.h"
  "runner.cpp"
  "runner.h"
  "runner.rc"
  "resource.h"
)

# Apply Flutter's standard settings (binary name, output directory, etc.)
apply_standard_settings(${BINARY_NAME})

# Set Flutter library location
set(FLUTTER_LIBRARY "${FLUTTER_ROOT}/bin/flutter_windows.dll")
