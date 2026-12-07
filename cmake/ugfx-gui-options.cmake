# Options of the ugfx-gui module.
#
# Every option is a normal cache variable, so a parent project and
# CPMAddPackage(... OPTIONS ...) can override it. FORCE is never used.
#
# The module is hardware independent: it does not contain a display driver or
# a board port. The parent project provides the driver and exposes its
# gdisp_lld_config.h through the ugfx_gui_gdisp_config interface target.

include_guard(GLOBAL)

# CPM supplies normal variables. Keep their values in scope even with the
# cache-variable behavior of CMake 3.16.
function(_ugfx_gui_cache name type default_value description)
    set(${name} "${default_value}" CACHE ${type} "${description}")
endfunction()

# --- Operating system -------------------------------------------------------
_ugfx_gui_cache(UGFX_GUI_OS STRING "freertos"
    "uGFX OS backend: freertos, raw32, win32 or linux")
set_property(CACHE UGFX_GUI_OS PROPERTY STRINGS freertos raw32 win32 linux)

_ugfx_gui_cache(UGFX_GUI_HEAP_SIZE STRING "10240"
    "uGFX heap size (GFX_OS_HEAP_SIZE)")

# --- uGFX feature flags -----------------------------------------------------
option(UGFX_GUI_ENABLE_TEXT "Enable GDISP text support" ON)
option(UGFX_GUI_ENABLE_UTF8 "Enable GDISP UTF-8 support" OFF)
option(UGFX_GUI_ENABLE_IMAGES "Enable GDISP image support" OFF)
_ugfx_gui_cache(UGFX_GUI_IMAGE_FORMATS STRING "BMP"
    "Image decoders to enable: BMP, GIF, JPG, PNG, NATIVE (comma or semicolon separated)")
option(UGFX_GUI_ENABLE_WIDGETS "Enable GWIN widgets used by UGFX_GuiApp" ON)
option(UGFX_GUI_BUILD_APP "Build the C++ UGFX_GuiApp layer when widgets are available" ON)
option(UGFX_GUI_ENABLE_MULTITHREAD "Enable GDISP multithreading also without widgets" OFF)
option(UGFX_GUI_ENABLE_USER_FONTS "Enable user-provided fonts" ON)

_ugfx_gui_cache(UGFX_GUI_PIXELFORMAT STRING ""
    "Optional GDISP pixel format (MONO, RGB565, RGB888). Empty uses the external driver's GDISP_LLD_PIXELFORMAT")
set_property(CACHE UGFX_GUI_PIXELFORMAT PROPERTY STRINGS "" MONO RGB565 RGB888)

_ugfx_gui_cache(UGFX_GUI_FONTS STRING "fixed_5x8;fixed_7x14"
    "Built-in uGFX fonts to compile in (semicolon separated)")

_ugfx_gui_cache(UGFX_GUI_CONFIG_DIR PATH ""
    "Directory that contains a custom gfxconf.h; empty generates it from the template")

option(UGFX_GUI_BUILD_TESTS "Build module tests and helper targets" OFF)

# --- Validation -------------------------------------------------------------
if(UGFX_GUI_CONFIG_DIR)
    if(NOT EXISTS "${UGFX_GUI_CONFIG_DIR}/gfxconf.h")
        message(FATAL_ERROR "UGFX_GUI_CONFIG_DIR='${UGFX_GUI_CONFIG_DIR}' does not contain gfxconf.h.")
    endif()
    return()
endif()

if(UGFX_GUI_ENABLE_WIDGETS AND NOT UGFX_GUI_ENABLE_TEXT)
    message(FATAL_ERROR "UGFX_GUI_ENABLE_WIDGETS requires UGFX_GUI_ENABLE_TEXT=ON.")
endif()

set(_ugfx_gui_os_known freertos raw32 win32 linux)
string(TOLOWER "${UGFX_GUI_OS}" _ugfx_gui_os_lc)
if(NOT _ugfx_gui_os_lc IN_LIST _ugfx_gui_os_known)
    message(FATAL_ERROR
        "UGFX_GUI_OS='${UGFX_GUI_OS}' is not supported. Use one of: ${_ugfx_gui_os_known}.")
endif()
string(TOUPPER "${_ugfx_gui_os_lc}" _ugfx_gui_os_uc)
set(UGFX_GUI_OS_DEFINE "GFX_USE_OS_${_ugfx_gui_os_uc}")

if(NOT "${UGFX_GUI_HEAP_SIZE}" MATCHES "^[0-9]+$" OR "${UGFX_GUI_HEAP_SIZE}" LESS 1)
    message(FATAL_ERROR
        "UGFX_GUI_HEAP_SIZE must be a positive integer, got '${UGFX_GUI_HEAP_SIZE}'.")
endif()

# The pixel format is optional. When empty, gdisp.h falls back to
# GDISP_LLD_PIXELFORMAT from the external driver's gdisp_lld_config.h.
if(UGFX_GUI_PIXELFORMAT)
    string(TOUPPER "${UGFX_GUI_PIXELFORMAT}" _ugfx_gui_pixelformat_uc)
    set(_ugfx_gui_pixelformats MONO RGB565 RGB888)
    if(NOT _ugfx_gui_pixelformat_uc IN_LIST _ugfx_gui_pixelformats)
        message(FATAL_ERROR
            "UGFX_GUI_PIXELFORMAT='${UGFX_GUI_PIXELFORMAT}' is not supported. "
            "Use one of: ${_ugfx_gui_pixelformats}, or leave it empty.")
    endif()
    set(UGFX_GUI_PIXELFORMAT_LINE
        "#define GDISP_PIXELFORMAT                            GDISP_PIXELFORMAT_${_ugfx_gui_pixelformat_uc}")
else()
    set(UGFX_GUI_PIXELFORMAT_LINE
        "/* GDISP_PIXELFORMAT is inherited from the external driver's GDISP_LLD_PIXELFORMAT. */")
endif()

# Font handling. The list is explicit so a typo is reported during configure
# instead of silently producing a gfxconf.h without the requested font.
set(_ugfx_gui_known_fonts
    UI1 UI2 LARGENUMBERS
    DEJAVUSANS10 DEJAVUSANS12 DEJAVUSANS16 DEJAVUSANS20 DEJAVUSANS24 DEJAVUSANS32
    DEJAVUSANSBOLD12
    FIXED_10X20 FIXED_7X14 FIXED_5X8
    DEJAVUSANS12_AA DEJAVUSANS16_AA DEJAVUSANS20_AA DEJAVUSANS24_AA DEJAVUSANS32_AA
    DEJAVUSANSBOLD12_AA)

foreach(_ugfx_gui_font IN LISTS _ugfx_gui_known_fonts)
    set(UGFX_GUI_FONT_${_ugfx_gui_font}_VAL FALSE)
endforeach()

foreach(_ugfx_gui_font IN LISTS UGFX_GUI_FONTS)
    string(STRIP "${_ugfx_gui_font}" _ugfx_gui_font)
    string(TOUPPER "${_ugfx_gui_font}" _ugfx_gui_font_uc)
    if(NOT _ugfx_gui_font_uc IN_LIST _ugfx_gui_known_fonts)
        message(FATAL_ERROR
            "Unknown font '${_ugfx_gui_font}' in UGFX_GUI_FONTS. Known fonts: ${_ugfx_gui_known_fonts}.")
    endif()
    set(UGFX_GUI_FONT_${_ugfx_gui_font_uc}_VAL TRUE)
endforeach()

set(UGFX_GUI_IMAGE_DECODERS "")
if(UGFX_GUI_ENABLE_IMAGES)
    set(_ugfx_gui_image_formats BMP GIF JPG PNG NATIVE)
    string(TOUPPER "${UGFX_GUI_IMAGE_FORMATS}" _ugfx_gui_decoders)
    string(REPLACE "," ";" _ugfx_gui_decoders "${_ugfx_gui_decoders}")
    if("${_ugfx_gui_decoders}" STREQUAL "")
        message(FATAL_ERROR "UGFX_GUI_ENABLE_IMAGES requires at least one UGFX_GUI_IMAGE_FORMATS entry.")
    endif()
    list(REMOVE_DUPLICATES _ugfx_gui_decoders)
    foreach(_ugfx_gui_decoder IN LISTS _ugfx_gui_decoders)
        string(STRIP "${_ugfx_gui_decoder}" _ugfx_gui_decoder)
        if(NOT _ugfx_gui_decoder IN_LIST _ugfx_gui_image_formats)
            message(FATAL_ERROR "Unknown image decoder '${_ugfx_gui_decoder}'. Use: ${_ugfx_gui_image_formats}.")
        endif()
        string(APPEND UGFX_GUI_IMAGE_DECODERS "#define GDISP_NEED_IMAGE_${_ugfx_gui_decoder} TRUE\n")
    endforeach()
endif()

# --- gfxconf.h values -------------------------------------------------------
# uGFX expects TRUE/FALSE, not ON/OFF or 1/0.
function(_ugfx_gui_gfx_bool out_var value)
    if(${value})
        set(${out_var} "TRUE" PARENT_SCOPE)
    else()
        set(${out_var} "FALSE" PARENT_SCOPE)
    endif()
endfunction()

_ugfx_gui_gfx_bool(UGFX_GUI_ENABLE_TEXT_VAL "${UGFX_GUI_ENABLE_TEXT}")
_ugfx_gui_gfx_bool(UGFX_GUI_ENABLE_UTF8_VAL "${UGFX_GUI_ENABLE_UTF8}")
_ugfx_gui_gfx_bool(UGFX_GUI_ENABLE_IMAGES_VAL "${UGFX_GUI_ENABLE_IMAGES}")
_ugfx_gui_gfx_bool(UGFX_GUI_ENABLE_MULTITHREAD_VAL "${UGFX_GUI_ENABLE_MULTITHREAD}")
_ugfx_gui_gfx_bool(UGFX_GUI_ENABLE_USER_FONTS_VAL "${UGFX_GUI_ENABLE_USER_FONTS}")

if(UGFX_GUI_ENABLE_WIDGETS)
    set(UGFX_GUI_ENABLE_MULTITHREAD_VAL TRUE)
    set(UGFX_GUI_GFX_USE_GWIN_VAL TRUE)
    set(UGFX_GUI_GWIN_WIDGETS_BLOCK
"#define GWIN_NEED_WINDOWMANAGER                      TRUE
   #define GWIN_REDRAW_IMMEDIATE                     TRUE
#define GWIN_NEED_WIDGET                             TRUE
    #define GWIN_NEED_LABEL                          TRUE
#define GWIN_NEED_CONTAINERS                         TRUE
    #define GWIN_NEED_CONTAINER                      TRUE
")
else()
    set(UGFX_GUI_GFX_USE_GWIN_VAL FALSE)
    set(UGFX_GUI_GWIN_WIDGETS_BLOCK "")
endif()
