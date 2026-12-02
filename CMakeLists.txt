cmake_minimum_required(VERSION 3.16)

file(STRINGS "${CMAKE_CURRENT_SOURCE_DIR}/VERSION" MIR_GUI_VERSION)
project(mir-gui VERSION "${MIR_GUI_VERSION}" LANGUAGES C)

include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/mir-gui-options.cmake")

# ---------------------------------------------------------------------------
# External inputs
#
# The module does not ship a display driver, board port or OS glue. The parent
# project fills these interface targets from its own tree:
#
#   target_link_libraries(mir_gui_os INTERFACE <freertos-and-board-target>)
#   target_include_directories(mir_gui_gdisp_config INTERFACE
#       "${MY_DISPLAY_DRIVER_DIR}/Inc")   # must contain gdisp_lld_config.h
#
# gdisp_lld_config.h is required because uGFX includes it from gdisp.h in
# single-driver mode.
# ---------------------------------------------------------------------------
add_library(mir_gui_os INTERFACE)
add_library(mir_gui::os ALIAS mir_gui_os)

add_library(mir_gui_gdisp_config INTERFACE)
add_library(mir_gui::gdisp_config ALIAS mir_gui_gdisp_config)

# ---------------------------------------------------------------------------
# gfxconf.h
#
# mir_gui_ugfx exports the selected header to the driver and its consumers.
# ---------------------------------------------------------------------------
if(MIR_GUI_CONFIG_DIR)
    get_filename_component(MIR_GUI_CONFIG_INCLUDE_DIR "${MIR_GUI_CONFIG_DIR}" ABSOLUTE)
else()
    set(MIR_GUI_CONFIG_INCLUDE_DIR "${CMAKE_CURRENT_BINARY_DIR}/generated/include")
    file(MAKE_DIRECTORY "${MIR_GUI_CONFIG_INCLUDE_DIR}")
    configure_file(
        "${CMAKE_CURRENT_SOURCE_DIR}/cmake/gfxconf.h.in"
        "${MIR_GUI_CONFIG_INCLUDE_DIR}/gfxconf.h"
        @ONLY)
endif()

# ---------------------------------------------------------------------------
# Core libraries
# ---------------------------------------------------------------------------
add_subdirectory(UGFX)
if(MIR_GUI_BUILD_APP AND (MIR_GUI_CONFIG_DIR OR MIR_GUI_ENABLE_WIDGETS))
    enable_language(CXX)
    add_subdirectory(UGFX_GuiApp)
endif()

if(MIR_GUI_BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()
