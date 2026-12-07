# Configure each consumer in its own build tree, with its own gfxconf and LLD.
foreach(profile IN ITEMS widgets core custom)
    set(build_options "-DPROFILE=${profile}" "-DCPM_FILE:FILEPATH=${CPM_FILE}")
    if(NOT CMAKE_CROSSCOMPILING)
        list(APPEND build_options "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}")
        if(CMAKE_CXX_COMPILER)
            list(APPEND build_options "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}")
        endif()
    endif()
    add_test(NAME ugfx_gui.consumer.${profile}
        COMMAND "${CMAKE_CTEST_COMMAND}" --build-and-test
            "${CMAKE_CURRENT_SOURCE_DIR}/consumer" "${CMAKE_CURRENT_BINARY_DIR}/${profile}"
            --build-generator "${CMAKE_GENERATOR}"
            --build-config Debug
            --build-options ${build_options}
            --test-command "${CMAKE_CTEST_COMMAND}" -C Debug --output-on-failure)
endforeach()
