# Base classes for GUI applications built on uGFX.

set(UGFX_GUIAPP_SOURCES
    "${CMAKE_CURRENT_SOURCE_DIR}/Src/UGFX_GuiAppBase.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/Src/UGFX_GuiAppAnimationBase.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/Src/UGFX_ViewBase.cpp"
)

add_library(mir_gui_app STATIC ${UGFX_GUIAPP_SOURCES})
add_library(mir_gui::app ALIAS mir_gui_app)

target_include_directories(mir_gui_app
    PUBLIC
        "${CMAKE_CURRENT_SOURCE_DIR}/Inc"
)

target_link_libraries(mir_gui_app
    PUBLIC
        mir_gui::ugfx
)

target_compile_features(mir_gui_app PUBLIC cxx_std_11)
