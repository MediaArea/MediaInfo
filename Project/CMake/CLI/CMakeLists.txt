cmake_minimum_required(VERSION 3.5.0...4.3.0)

project(MediaInfo_CLI)

option(MEDIAINFO_CLI_STATIC "Link MediaInfo CLI statically" ON)

list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_LIST_DIR}/CMake/Modules")

if(MSVC)
    if(NOT "${CMAKE_VERSION}" VERSION_LESS "3.13")
        add_compile_options(/GS /W3 /guard:cf /sdl)
        add_link_options(/guard:cf)
        if(CMAKE_CXX_COMPILER_ARCHITECTURE_ID STREQUAL ARM64)
            add_compile_options(/guard:ehcont /guard:signret)
            add_link_options(/guard:ehcont /guard:delayloadsignret)
        endif()
        if(CMAKE_CXX_COMPILER_ARCHITECTURE_ID STREQUAL x64)
            add_compile_options(/guard:ehcont)
            add_link_options(/guard:ehcont /CETCOMPAT)
        endif()
        if(CMAKE_CXX_COMPILER_ARCHITECTURE_ID STREQUAL X86)
            add_compile_options()
            add_link_options(/CETCOMPAT)
        endif()
    else()
        message(WARNING "CMake < 3.13: Compiler/linker security mitigation flags for MSVC are not automatically added.")
    endif()
endif()

set(CLI_SOURCES
    ${CMAKE_CURRENT_SOURCE_DIR}/../../../Source/CLI/CLI_Main.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/../../../Source/CLI/CommandLine_Parser.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/../../../Source/CLI/Help.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/../../../Source/Common/Core.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/../../../Source/CLI/MediaInfo_CLI.rc
    ${CMAKE_CURRENT_SOURCE_DIR}/../../../Source/Resource/longpathaware.manifest
    ${CMAKE_CURRENT_SOURCE_DIR}/segmentheap.manifest
)

add_executable(mediainfo_cli ${CLI_SOURCES})

set_target_properties(mediainfo_cli PROPERTIES OUTPUT_NAME mediainfo)

target_compile_definitions(mediainfo_cli PRIVATE _UNICODE UNICODE)

include(EnableLatestCXX)
enable_latest_cxx(mediainfo_cli)

include_directories(${CMAKE_CURRENT_SOURCE_DIR}/../../../Source)

if(MEDIAINFO_CLI_STATIC)
    # Prefer static libraries
    set(CMAKE_FIND_LIBRARY_SUFFIXES .a .lib ${CMAKE_FIND_LIBRARY_SUFFIXES})

    # Check and auto download dependencies 
    if(NOT "${CMAKE_VERSION}" VERSION_LESS "3.14")
        macro(ensure_dependency NAME REPO LOCAL_PATH CMAKELISTS_SUBDIR)
            if(NOT EXISTS "${LOCAL_PATH}/${CMAKELISTS_SUBDIR}/CMakeLists.txt")
                message(STATUS "${NAME} not found at ${LOCAL_PATH}. Downloading...")
                include(FetchContent)
                FetchContent_Declare(
                    ${NAME}
                    GIT_REPOSITORY ${REPO}
                    GIT_SHALLOW    TRUE
                    SOURCE_DIR     "${LOCAL_PATH}"
                    SOURCE_SUBDIR  does-not-exist-we-want-to-download-only-not-autobuild
                    BINARY_DIR     "${CMAKE_CURRENT_BINARY_DIR}/${NAME}"
                )
                FetchContent_MakeAvailable(${NAME})
            else()
                message(STATUS "Found local ${NAME} at ${LOCAL_PATH}")
            endif()
        endmacro()
        if((WIN32 OR BUILD_BROTLI) AND (NOT DEFINED ENABLE_BROTLI OR ENABLE_BROTLI))
            ensure_dependency(Brotli "https://github.com/MediaArea/brotli.git" "${CMAKE_CURRENT_SOURCE_DIR}/../../../../brotli" "")
        endif()
        if(WIN32 OR BUILD_ZLIB)
            ensure_dependency(zlib "https://github.com/MediaArea/zlib.git" "${CMAKE_CURRENT_SOURCE_DIR}/../../../../zlib" "")
        endif()
        if(WIN32 OR BUILD_ZENLIB)
            ensure_dependency(ZenLib "https://github.com/MediaArea/ZenLib.git" "${CMAKE_CURRENT_SOURCE_DIR}/../../../../ZenLib" "Project/CMake")
        endif()
        ensure_dependency(MediaInfoLib "https://github.com/MediaArea/MediaInfoLib.git" "${CMAKE_CURRENT_SOURCE_DIR}/../../../../MediaInfoLib" "Project/CMake")
    endif()

    add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/../../../../MediaInfoLib/Project/CMake ${CMAKE_CURRENT_BINARY_DIR}/MediaInfoLib)
    include_directories(${CMAKE_CURRENT_SOURCE_DIR}/../../../../MediaInfoLib/Source)

    # Link libraries
    target_link_libraries(mediainfo_cli
        PRIVATE
        mediainfo
    )
else()
    target_compile_definitions(mediainfo_cli PRIVATE MEDIAINFO_DLL_RUNTIME)
    find_package(ZLIB REQUIRED)
    find_package(Threads REQUIRED)
    find_package(MediaInfoLib REQUIRED)
    find_package(ZenLib REQUIRED)


    # Link libraries
    target_link_libraries(mediainfo_cli
        PRIVATE
        mediainfo
        "${ZenLib_LIBRARY}"
        ZLIB::ZLIB
        Threads::Threads
    )
endif()

install(TARGETS mediainfo_cli DESTINATION bin)

option(MEDIAINFO_GUI_COUNT_TESTS "Build portable GUI count formatting tests" OFF)
if(MEDIAINFO_GUI_COUNT_TESTS)
    if(NOT MEDIAINFO_CLI_STATIC)
        message(FATAL_ERROR "GUI count tests require MEDIAINFO_CLI_STATIC=ON")
    endif()
    enable_testing()
    add_executable(gui_count_format
        ../../../Source/Tests/CountFormat.cpp
        ../../../Source/Common/Core.cpp
        ../../../Source/GUI/Common/GUI_Main_Common_Core.cpp
        ../../../Source/GUI/Common/GUI_Main_Easy_Core.cpp
        ../../../Source/GUI/Common/GUI_Main_Easy_Box_Core.cpp)
    target_include_directories(gui_count_format PRIVATE ../../../../ZenLib/Source)
    target_compile_definitions(gui_count_format PRIVATE _UNICODE UNICODE)
    set_target_properties(gui_count_format PROPERTIES CXX_STANDARD 11 CXX_STANDARD_REQUIRED ON)
    if(MSVC)
        target_compile_options(gui_count_format PRIVATE /utf-8)
    endif()
    target_link_libraries(gui_count_format PRIVATE mediainfo)
    add_test(NAME gui_count_format COMMAND gui_count_format
        "${CMAKE_CURRENT_SOURCE_DIR}/../../../Source/Resource/Plugin/Language")
endif()
