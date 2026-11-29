function(enable_latest_cxx target)

if(NOT "${CMAKE_VERSION}" VERSION_LESS "3.8")
    set_target_properties(${target} PROPERTIES 
        CXX_STANDARD_REQUIRED ON
        CXX_EXTENSIONS OFF
    )

    # No scan for C++ modules (done by CMake 3.28+ from C++20), the sources don't use them and with GCC it makes the
    # compilations not cacheable by ccache; C++17 at most with older CMake
    if(NOT "${CMAKE_VERSION}" VERSION_LESS "3.28")
        set_target_properties(${target} PROPERTIES CXX_SCAN_FOR_MODULES OFF)
        set(_known_standards 26 23 20 17 14 11)
    else()
        set(_known_standards 17 14 11)
    endif()

    # User override
    if(DEFINED CMAKE_CXX_STANDARD)
        target_compile_features(${target} PRIVATE cxx_std_${CMAKE_CXX_STANDARD})
        return()
    endif()

    # Select highest available from list of supported
    foreach(std ${_known_standards})
        list(FIND CMAKE_CXX_COMPILE_FEATURES "cxx_std_${std}" _index)
        if(NOT _index EQUAL -1)
            target_compile_features(${target} PRIVATE cxx_std_${std})
            message(STATUS "'${target}' is using latest available C++ standard: C++${std}")
            return()
        endif()
    endforeach()

    # Unsupported C++ version
    message(FATAL_ERROR "Compiler ${CMAKE_CXX_COMPILER_ID} does not support C++11 or newer.")
else()
    set_target_properties(${target} PROPERTIES
        CXX_STANDARD 11
        CXX_STANDARD_REQUIRED YES
        CXX_EXTENSIONS NO
    )
    message(STATUS "${target}: Use CMake > 3.8 to automatically use the latest available C++ standard.")
endif()

endfunction()
