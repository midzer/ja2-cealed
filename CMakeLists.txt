cmake_minimum_required(VERSION 3.21)
project(ja2-cealed LANGUAGES C)
set(JA2_VERSION "1.0.0-rc.2")    # the only place for the version, also read by tools/package.sh

if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Debug CACHE STRING "Build type" FORCE)
endif()

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# --- Options, mapped to the defines of the original source ---

set(JA2_LANGUAGES ENGLISH GERMAN RUSSIAN DUTCH POLISH FRENCH ITALIAN)
set(JA2_LANGUAGE ENGLISH CACHE STRING "Game language, must match the game data")
set_property(CACHE JA2_LANGUAGE PROPERTY STRINGS ${JA2_LANGUAGES})
if(NOT JA2_LANGUAGE IN_LIST JA2_LANGUAGES)
    message(FATAL_ERROR "JA2_LANGUAGE must be one of: ${JA2_LANGUAGES}")
endif()

option(JA2_DEMO     "Build the demo version" OFF)
option(JA2_DEMO_ADS "Show the advertisements of the demo" OFF)
option(JA2_BETA     "Beta version features" OFF)
option(JA2_TEST     "Test version features, includes beta and editor" OFF)
option(JA2_EDITOR   "Include the map editor" OFF)
option(JA2_STATIC_SDL "Link SDL2 into the program" OFF)
if(JA2_DEMO_ADS AND NOT JA2_DEMO)
    message(FATAL_ERROR "JA2_DEMO_ADS needs JA2_DEMO")
endif()

include(cmake/CompilerFlags.cmake)
# Release builds without debug information and symbols, debug builds optimized as far as
# the debugger allows. After the options of CMake for the build type, so these win
add_compile_options("$<$<CONFIG:Release>:-O3;-g0>" "$<$<CONFIG:Debug>:-Og;-g>")
if(NOT APPLE)
    add_link_options($<$<CONFIG:Release>:-s>)   # the linker of Apple does not know it
endif()
set(SDL2_NO_MWINDOWS ON)    # the tests are console programs
find_package(SDL2 REQUIRED CONFIG)

set(JA2_SDL2 SDL2::SDL2)
if(JA2_STATIC_SDL)
    set(JA2_SDL2 SDL2::SDL2-static)
endif()
if(WIN32)
    # The oldest Windows the program runs on: XP for 32 bit, XP x64 and
    # Server 2003 for 64 bit. The headers
    # then hide newer functions, and Windows reads the version of the subsystem from the
    # program and refuses to start it when its own one is lower
    if(CMAKE_SIZEOF_VOID_P EQUAL 4)
        set(winnt 0x0501)
        set(winnt_major 5)
        set(winnt_minor 1)
    else()
        set(winnt 0x0502)
        set(winnt_major 5)
        set(winnt_minor 2)
    endif()
    set(JA2_WIN32_WINNT ${winnt} CACHE STRING "Oldest Windows version, as value of _WIN32_WINNT")
    set(JA2_SUBSYSTEM_VERSION ${winnt_major}.${winnt_minor} CACHE STRING "Oldest Windows version, as major.minor in the program file")
    if(NOT JA2_SUBSYSTEM_VERSION MATCHES "^([0-9]+)\\.([0-9]+)$")
        message(FATAL_ERROR "JA2_SUBSYSTEM_VERSION must be like 5.1")
    endif()
    add_compile_definitions(_WIN32_WINNT=${JA2_WIN32_WINNT} WINVER=${JA2_WIN32_WINNT})
    add_link_options(
        -Wl,--major-subsystem-version=${CMAKE_MATCH_1},--minor-subsystem-version=${CMAKE_MATCH_2}
        -Wl,--major-os-version=${CMAKE_MATCH_1},--minor-os-version=${CMAKE_MATCH_2})
    # SSE2 for all floating point, so 32 and 64 bit calculate the same. Without -mfpmath
    # the 32 bit program would use the x87 unit, which is more precise in between.
    # Windows and SDL call the 32 bit program with a stack aligned to 4 bytes, SSE needs 16
    add_compile_options(-msse2)
    if(CMAKE_SIZEOF_VOID_P EQUAL 4)
        add_compile_options(-mfpmath=sse -mstackrealign)
    endif()
    add_link_options(-static)   # no DLLs of the compiler, SDL2.dll is the only one
    if(NOT JA2_STATIC_SDL)
        # Windows looks for it in the folder of the program
        foreach(dir bin tests)
            list(APPEND copy_dll COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_BINARY_DIR}/${dir}
                COMMAND ${CMAKE_COMMAND} -E copy_if_different $<TARGET_FILE:SDL2::SDL2> ${CMAKE_BINARY_DIR}/${dir}/SDL2.dll)
        endforeach()
        add_custom_target(sdl2_dll ALL ${copy_dll})
    endif()
endif()

add_subdirectory(third_party/libsmacker)

add_library(ja2_common INTERFACE)
target_link_libraries(ja2_common INTERFACE ja2_flags ${JA2_SDL2} smacker)
target_compile_definitions(ja2_common INTERFACE
    JA2
    CALLBACKTIMER
    # The original always builds with these, they select the "* All.h" headers
    PRECOMPILEDHEADERS
    JA2_PRECOMPILED_HEADERS
    NO_ZLIB_COMPRESSION
    $<$<CONFIG:Debug>:FORCE_ASSERTS_ON>
    ${JA2_LANGUAGE}
    $<$<BOOL:${JA2_DEMO}>:JA2DEMO>
    $<$<BOOL:${JA2_DEMO_ADS}>:JA2DEMOADS>
    $<$<BOOL:${JA2_BETA}>:JA2BETAVERSION>
    $<$<BOOL:${JA2_TEST}>:JA2TESTVERSION>
    $<$<BOOL:${JA2_EDITOR}>:JA2EDITOR>
)
target_include_directories(ja2_common INTERFACE
    src/SGP
    src
    src/TileEngine
    src/Tactical
    src/Utils
    src/TacticalAI
    src/Editor
    src/Strategic
    src/Laptop
)

# One object library per project file of the original source. The modules
# depend on each other in circles, so normal static libraries do not work.
set(JA2_MODULES "" CACHE INTERNAL "")
function(ja2_add_module name)
    add_library(ja2_${name} OBJECT ${ARGN})
    target_link_libraries(ja2_${name} PUBLIC ja2_common)
    set(JA2_MODULES ${JA2_MODULES} ja2_${name} CACHE INTERNAL "")
endfunction()

add_subdirectory(src/SGP)
add_subdirectory(src)
add_subdirectory(src/Tactical)
add_subdirectory(src/Strategic)
add_subdirectory(src/TileEngine)
add_subdirectory(src/Laptop)
add_subdirectory(src/Editor)
add_subdirectory(src/Utils)
add_subdirectory(src/TacticalAI)

add_executable(ja2 WIN32)
set_target_properties(ja2 PROPERTIES RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)
target_link_libraries(ja2 PRIVATE ${JA2_MODULES})
if(WIN32)
    enable_language(RC)
    target_sources(ja2 PRIVATE src/Res/ja2.rc)   # icon and version
    target_link_libraries(ja2 PRIVATE SDL2::SDL2main)
else()
    target_link_libraries(ja2 PRIVATE m)
endif()

# --- Tests, run with "ctest" ---

enable_testing()
add_subdirectory(tests)
