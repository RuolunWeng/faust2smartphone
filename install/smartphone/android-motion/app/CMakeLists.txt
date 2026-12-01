cmake_minimum_required(VERSION 3.4.1)

set(OSCCTRL false)
set(SOUNDFILE false)

add_library(dsp_faust SHARED
    src/main/cpp/java_interface_wrap.cpp
    src/main/cpp/DspFaust.cpp
    src/main/cpp/DspFaustMotion.cpp)

if(OSCCTRL)
    # Build OSC against the same Faust headers used to generate DspFaust.cpp.
    set(OSC_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/osclib")
    file(GLOB OSC_SOURCES
        "${OSC_SOURCE_DIR}/faust/src/*.cpp"
        "${OSC_SOURCE_DIR}/faust/src/lib/*.cpp"
        "${OSC_SOURCE_DIR}/faust/src/msg/*.cpp"
        "${OSC_SOURCE_DIR}/faust/src/nodes/*.cpp"
        "${OSC_SOURCE_DIR}/faust/src/osc/*.cpp"
        "${OSC_SOURCE_DIR}/oscpack/osc/*.cpp"
        "${OSC_SOURCE_DIR}/oscpack/ip/*.cpp"
        "${OSC_SOURCE_DIR}/oscpack/ip/posix/*.cpp")
    target_sources(dsp_faust PRIVATE ${OSC_SOURCES}
        "${OSC_SOURCE_DIR}/faust/src/threads/pthreads_impl.cpp")
    target_include_directories(dsp_faust PRIVATE
        "${OSC_SOURCE_DIR}/faust"
        "${OSC_SOURCE_DIR}/oscpack"
        "${OSC_SOURCE_DIR}/include"
        "${OSC_SOURCE_DIR}/faust/src/lib"
        "${OSC_SOURCE_DIR}/faust/src/osc"
        "${OSC_SOURCE_DIR}/faust/src/threads")
endif()

if(SOUNDFILE)
    add_library(libsndfile SHARED IMPORTED)
    set_target_properties(libsndfile PROPERTIES
        IMPORTED_LOCATION "${CMAKE_CURRENT_SOURCE_DIR}/lib/libsndfile/lib/${ANDROID_ABI}/libsndfile.so")
    target_include_directories(dsp_faust PRIVATE lib/libsndfile/include)
    target_link_libraries(dsp_faust libsndfile)
endif()

find_library(log-lib log)
target_link_libraries(dsp_faust ${log-lib})
