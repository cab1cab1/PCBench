cmake_minimum_required(VERSION 3.16)

project(PCBench_GUI
    VERSION 1.0.0
    DESCRIPTION "PCBench Hardware Benchmarking GUI"
    LANGUAGES CXX
)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTOUIC ON)
set(CMAKE_AUTORCC ON)

find_package(Qt6 REQUIRED COMPONENTS Widgets)

add_executable(PCBench
    src/main.cpp

    src/dashboard.h
    src/dashboard.cpp

    src/hardware_panel.h
    src/hardware_panel.cpp

    src/benchmark_panel.h
    src/benchmark_panel.cpp

    src/results_panel.h
    src/results_panel.cpp

    src/queue_panel.h
    src/queue_panel.cpp

    src/settings_panel.h
    src/settings_panel.cpp
)

target_link_libraries(PCBench
    PRIVATE
    Qt6::Widgets
)

target_include_directories(PCBench
    PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/src
)

install(TARGETS PCBench
    RUNTIME DESTINATION bin
)
