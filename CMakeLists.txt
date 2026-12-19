
cmake_minimum_required(VERSION 3.21)
project(vk_app CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# --------------------------------------------------
# Dependencies
# --------------------------------------------------

find_package(Vulkan REQUIRED)
find_package(glfw3 CONFIG REQUIRED)
find_program(SLANGC_EXECUTABLE NAMES slangc REQUIRED)

# --------------------------------------------------
# Executable
# --------------------------------------------------

add_executable(vk_app
    src/main.cpp

    src/vk_context/device.cpp
    src/vk_context/swapchain.cpp
    src/vk_context/command_pool.cpp
    src/vk_context/vk_context.cpp

    src/engine/images.cpp
    src/engine/buffers.cpp
    src/engine/descriptors.cpp
    src/engine/resources.cpp
    src/engine/recorder.cpp
    src/engine/camera.cpp
    src/engine/engine.cpp

    src/renderer/renderer.cpp
    src/renderer/renderpass.cpp
    src/renderer/graphics_pipeline.cpp
    src/renderer/compute_pipeline.cpp
    src/renderer/pipelines.cpp
    src/renderer/framebuffers.cpp
    src/renderer/syncer.cpp
)

add_subdirectory(src/glm)

target_include_directories(vk_app PRIVATE
    ${Vulkan_INCLUDE_DIRS}
    ${CMAKE_SOURCE_DIR}/src
)

target_link_libraries(vk_app PRIVATE
    Vulkan::Vulkan
    glfw
    glm::glm
)

# --------------------------------------------------
# Shader compilation
# --------------------------------------------------

set(SHADER_SOURCE_DIR "${CMAKE_SOURCE_DIR}/src/assets/shaders")
set(SHADER_OUTPUT_DIR "${CMAKE_SOURCE_DIR}/src/assets/spvs")
set(SHADER_MODULE_DIR "${CMAKE_SOURCE_DIR}/src/assets/modules")

file(MAKE_DIRECTORY
    "${SHADER_OUTPUT_DIR}"
    "${SHADER_MODULE_DIR}"
)

# Compile shared utils module
set(UTILS_MODULE "${SHADER_MODULE_DIR}/utils.slang-module")

add_custom_command(
    OUTPUT "${UTILS_MODULE}"

    COMMAND "${SLANGC_EXECUTABLE}"
        "${SHADER_SOURCE_DIR}/utils.slang"
        -o "${UTILS_MODULE}"

    DEPENDS
        "${SHADER_SOURCE_DIR}/utils.slang"

    COMMENT "Compiling utils.slang"
    VERBATIM
)

# Shader compilation function
function(compile_shader NAME STAGE)

    set(SOURCE "${SHADER_SOURCE_DIR}/${NAME}.slang")
    set(OUTPUT "${SHADER_OUTPUT_DIR}/${NAME}.spv")

    add_custom_command(
        OUTPUT "${OUTPUT}"

        COMMAND "${SLANGC_EXECUTABLE}"
            "${SOURCE}"
            -I "${SHADER_MODULE_DIR}"
            -target spirv
            -profile spirv_1_5
            -entry main
            -stage "${STAGE}"
            -o "${OUTPUT}"

        DEPENDS
            "${SOURCE}"
            "${UTILS_MODULE}"

        COMMENT "Compiling ${NAME}.slang"
        VERBATIM
    )

    set(SHADER_OUTPUTS
        ${SHADER_OUTPUTS}
        "${OUTPUT}"
        PARENT_SCOPE
    )

endfunction()

# Register shaders
set(SHADER_OUTPUTS)

compile_shader(vert vertex)
compile_shader(frag fragment)
compile_shader(raymarchDensity compute)
compile_shader(initialization compute)
compile_shader(applyExternalForces compute)
compile_shader(advectVelocities compute)
compile_shader(solvePressure compute)
compile_shader(applyPressureForce compute)
compile_shader(advectScalars compute)
compile_shader(persistData compute)

# Aggregate shader target
add_custom_target(compile_shaders
    DEPENDS
        "${UTILS_MODULE}"
        ${SHADER_OUTPUTS}
)

# Build shaders before application
add_dependencies(vk_app compile_shaders)
