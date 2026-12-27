cmake_minimum_required(VERSION 3.27)
project(gtkblur DESCRIPTION "Window blur for GTK4 apps on Hyprland" VERSION 1.0)

set(CMAKE_CXX_STANDARD 23)

add_library(gtkblur SHARED main.cpp)

find_package(PkgConfig REQUIRED)
pkg_check_modules(deps REQUIRED IMPORTED_TARGET hyprland libdrm libinput libudev pixman-1 wayland-server xkbcommon)
target_link_libraries(gtkblur PRIVATE rt PkgConfig::deps)

install(TARGETS gtkblur)
