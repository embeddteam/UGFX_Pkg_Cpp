# uGFX 2.9 core with the local extensions used by UGFX_GuiApp.

set(UGFX_SOURCES
    "${CMAKE_CURRENT_SOURCE_DIR}/Extended/gfx_mk_extended.c"
)

add_library(ugfx_gui_ugfx STATIC ${UGFX_SOURCES})
add_library(ugfx_gui::ugfx ALIAS ugfx_gui_ugfx)

target_compile_definitions(ugfx_gui_ugfx PUBLIC
    UGFX_GUI_CONFIG_HEADER="${UGFX_GUI_CONFIG_INCLUDE_DIR}/gfxconf.h")

target_include_directories(ugfx_gui_ugfx
    PUBLIC
        "${UGFX_GUI_CONFIG_INCLUDE_DIR}"
        "${CMAKE_CURRENT_SOURCE_DIR}/ugfx_2.9"
        "${CMAKE_CURRENT_SOURCE_DIR}/Extended"
        "${CMAKE_CURRENT_SOURCE_DIR}/RomFiles"
)

# Filled by the parent project: OS/board headers and the external driver's
# gdisp_lld_config.h. Both are interface-only inputs.
target_link_libraries(ugfx_gui_ugfx
    PUBLIC
        ugfx_gui::os
        ugfx_gui::gdisp_config
)

if(CMAKE_C_COMPILER_ID MATCHES "GNU|Clang")
    target_compile_options(ugfx_gui_ugfx PRIVATE -Wno-duplicate-decl-specifier)
endif()
