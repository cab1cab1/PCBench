cmake_minimum_required(VERSION 3.20)

project(PCBenchBridge
    VERSION 1.0.0
    LANGUAGES C
)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

add_library(pcbench_bridge SHARED
    src/bridge.c
    src/loader.c
    src/dispatcher.c
    src/events.c
)

target_include_directories(pcbench_bridge
    PUBLIC
        ${CMAKE_CURRENT_SOURCE_DIR}/include
    PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/src
)

target_compile_definitions(pcbench_bridge
    PRIVATE PCBENCH_BRIDGE_BUILD
)

if(NOT WIN32)
    target_link_libraries(pcbench_bridge
        PRIVATE
            ${CMAKE_DL_LIBS}
    )
endif()

set_target_properties(pcbench_bridge PROPERTIES
    OUTPUT_NAME "pcbench_bridge"
    VERSION ${PROJECT_VERSION}
    SOVERSION 1
    C_VISIBILITY_PRESET hidden
    VISIBILITY_INLINES_HIDDEN YES
)

install(
    TARGETS pcbench_bridge
    LIBRARY DESTINATION lib
    RUNTIME DESTINATION bin
    ARCHIVE DESTINATION lib
)

install(
    FILES include/pcbench_abi.h
    DESTINATION include/pcbench
)
