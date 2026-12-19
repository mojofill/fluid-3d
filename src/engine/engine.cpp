#include "engine.hpp"
#include <iostream>
#include <chrono>

#define GRAVITY 1000.0f
#define DELTA_TIME 0.01
#define WEIGHT_SOR 1.5f
#define NUM_PRESSURE_SOLVE_ITERATIONS 10
#define FLUID_DENSITY 1.0f
#define NUM_SUBSTEPS 2
#define COOLING_COEFFICIENT 0.0
#define AMBIENT_TEMPERATURE 0
#define BUOYANT_FORCE_COEFFICIENT 100
#define SMOKE_BUOYANCY_COEFFICIENT 100
#define DENSITY_DISSIPATION_COEFFICIENT 0
#define VISCOSITY_COEFFICIENT 0
#define TEMPERATURE_DIFFUSION_COEFFICIENT 0

void Engine::init(VulkanContext *vko) {
    // must check viscosity time step restriction
    if (VISCOSITY_COEFFICIENT > 0 && DELTA_TIME / (float) NUM_SUBSTEPS > 1 / ((6.0f * VISCOSITY_COEFFICIENT))) {
        std::cout << "fatal: simulation is numerically unstable. must decrease delta time, or decrease viscosity coefficient" << std::endl;
        std::exit(1);
    }

    // as well as temperature diffusion stability restriction
    if (TEMPERATURE_DIFFUSION_COEFFICIENT > 0 && TEMPERATURE_DIFFUSION_COEFFICIENT * DELTA_TIME / (float) NUM_SUBSTEPS > 1 / 6.0f) {
        std::cout << "fatal: simulation is numerically unstable. must decrease delta time, or decrease diffusion coefficient" << std::endl;
        std::exit(1);
    }

    this->vko = vko;
    vko->engine = this;
    vko->resources = &resources;
    vko->numSubsteps = NUM_SUBSTEPS;
    vko->numPressureSolveIteration = NUM_PRESSURE_SOLVE_ITERATIONS;
    buffers.init(vko);
    images.init(vko);
    resources.init(vko, &buffers, &images);

    float w = 200;
    float l = 200;
    float h = 400;

    glm::vec3 minXYZ = glm::vec3(-w*0.5,-l*0.5,-h*0.5);
    glm::vec3 maxXYZ = glm::vec3( w*0.5, l*0.5, h*0.5);

    glm::ivec3 dimensions = maxXYZ - minXYZ;

    // initialize all resources
    resources.createDensityImages(maxXYZ.x - minXYZ.x, maxXYZ.y - minXYZ.y, maxXYZ.z - minXYZ.z);
    resources.createTemperatureImages(maxXYZ.x - minXYZ.x, maxXYZ.y - minXYZ.y, maxXYZ.z - minXYZ.z);
    resources.createStorageImage(vko->width, vko->height);
    resources.createXVelocitiesImages(dimensions.x, dimensions.y, dimensions.z);
    resources.createYVelocitiesImages(dimensions.x, dimensions.y, dimensions.z);
    resources.createZVelocitiesImages(dimensions.x, dimensions.y, dimensions.z);
    resources.createLinearSampler();
    resources.createSolidMap(dimensions.x, dimensions.y, dimensions.z);
    resources.createPressureMapImages(dimensions.x, dimensions.y, dimensions.z);

    descriptors.init(vko, &buffers, &images, &resources);
    renderer.init(vko, &buffers, &images, &descriptors, &resources, &recorder);

    Pipelines &pipelines = renderer.getPipelinesRef();

    pipelines.createComputePipeline(
        &descriptors,
        &pipelines.raymarchDensityPipeline.pipeline,
        &pipelines.raymarchDensityPipeline.layout,
        "./src/assets/spvs/raymarchDensity.spv"
    );
    pipelines.createComputePipeline(
        &descriptors,
        &pipelines.initializationComputePipeline.pipeline,
        &pipelines.initializationComputePipeline.layout,
        "./src/assets/spvs/initialization.spv"
    );
    pipelines.createComputePipeline(
        &descriptors,
        &pipelines.applyExternalForcesPipeline.pipeline,
        &pipelines.applyExternalForcesPipeline.layout,
        "./src/assets/spvs/applyExternalForces.spv"
    );
    pipelines.createComputePipeline(
        &descriptors,
        &pipelines.advectVelocitiesPipeline.pipeline,
        &pipelines.advectVelocitiesPipeline.layout,
        "./src/assets/spvs/advectVelocities.spv"
    );
    pipelines.createComputePipeline(
        &descriptors,
        &pipelines.solvePressurePipeline.pipeline,
        &pipelines.solvePressurePipeline.layout,
        "./src/assets/spvs/solvePressure.spv"
    );
    pipelines.createComputePipeline(
        &descriptors,
        &pipelines.applyPressureForcePipeline.pipeline,
        &pipelines.applyPressureForcePipeline.layout,
        "./src/assets/spvs/applyPressureForce.spv"
    );
    pipelines.createComputePipeline(
        &descriptors,
        &pipelines.advectScalarsPipeline.pipeline,
        &pipelines.advectScalarsPipeline.layout,
        "./src/assets/spvs/advectScalars.spv"
    );
    pipelines.createComputePipeline(
        &descriptors,
        &pipelines.persistDataPipeline.pipeline,
        &pipelines.persistDataPipeline.layout,
        "./src/assets/spvs/persistData.spv"
    );

    camera.init(glm::vec4(0,-200,0,1), glm::vec4(0,1,0,0), glm::vec4(1,0,0,0), glm::vec4(0,0,1,0));
    camera.lastX = vko->width/2;
    camera.lastY = vko->height/2;

    recorder.minXYZ = minXYZ;
    recorder.maxXYZ = maxXYZ;
}

void Engine::destroy() {
    renderer.destroy();
    descriptors.destroy();
    resources.destroy();
    images.destroy();
    buffers.destroy();
}

void keyCallback(GLFWwindow* window, int key, int scancode, int action, int mods) {
    VulkanContext *vko = (VulkanContext*) glfwGetWindowUserPointer(window);
    if (key == GLFW_KEY_ESCAPE && action == GLFW_RELEASE) {
        glfwSetWindowShouldClose(window, GLFW_TRUE);
    }
    if (key == GLFW_KEY_F11 && action == GLFW_RELEASE) {
        vko->borderless = !vko->borderless;
        GLFWmonitor* monitor = glfwGetPrimaryMonitor();
        const GLFWvidmode* mode = glfwGetVideoMode(monitor);

        if (vko->borderless) {
            // 1. Un-maximize first so Windows lets you resize/reposition freely
            glfwRestoreWindow(window);

            // 2. Remove title bar and cover the entire monitor
            int xpos, ypos;
            glfwGetMonitorPos(monitor, &xpos, &ypos);
            glfwSetWindowAttrib(window, GLFW_DECORATED, GLFW_FALSE);
            glfwSetWindowPos(window, xpos, ypos);
            glfwSetWindowSize(window, mode->width, mode->height);
        } else {
            // Restore title bar and let the OS maximize cleanly above the taskbar
            glfwSetWindowAttrib(window, GLFW_DECORATED, GLFW_TRUE);
            glfwMaximizeWindow(window);
        }

        vko->framebufferResized = 1;
    }
    if (key == GLFW_KEY_P && action == GLFW_RELEASE) {
        vko->paused = !vko->paused;
    }
    if (key == GLFW_KEY_R && action == GLFW_RELEASE) {
        vko->paused = true;
        ((Engine*) vko->engine)->initializeData(); // this is disgusting LOL
    }
    if (key == GLFW_KEY_L && action == GLFW_RELEASE) {
        vko->ping = 1 - vko->ping;
    }
    if (key == GLFW_KEY_F && action == GLFW_RELEASE) {
        vko->fast = 1 - vko->fast;
    }
}

void Engine::initializeData() {
    VkCommandBuffer commandBuffer = vko->beginSingleTimeCommand();
    for (int i = 0; i < 2; i++) {
        recorder.initializationComputeShader(vko->ping, commandBuffer);
        vko->ping = 1 - vko->ping;
    }
    recorder.persistDataComputeShader(vko->ping, commandBuffer);
    vko->ping = 1 - vko->ping;
    vko->endSingleTimeCommand(commandBuffer);
}

void Engine::mainLoop() {
    using clock = std::chrono::steady_clock;
    auto lastTime = clock::now();

    glfwSetKeyCallback(vko->device.window, keyCallback);

    uint32_t currentFrame = 0;

    while (!glfwWindowShouldClose(vko->device.window)) {
        glfwPollEvents();
        // get delta time
        auto currentTime = clock::now();
        std::chrono::duration<float, std::milli> deltaTime = currentTime - lastTime;
        lastTime = currentTime;

        float dtMs = deltaTime.count();
        float dt = dtMs / 1000.0f;

        // bro lowkey if it work it works, dont worry about it
        if (vko->frameCount == 1) {
            initializeData();
        }

        dt = fmin(dt, 0.1);

        camera.processEvents(vko->device.window, dt);
        // upload the uniform buffer
        UniformBufferObject uni {
            .camera = camera.toCameraUBO(),
            .minXYZ = glm::vec4(recorder.minXYZ, 0),
            .maxXYZ = glm::vec4(recorder.maxXYZ, 0),
            .frameCount = vko->frameCount,
            .g = GRAVITY,
            .dt = DELTA_TIME / (float) NUM_SUBSTEPS,
            .weightSOR = WEIGHT_SOR,
            .density = FLUID_DENSITY,
            .fast = vko->fast,
            .coolingCoefficient = COOLING_COEFFICIENT,
            .ambientTemperature = AMBIENT_TEMPERATURE,
            .buoyantForceCoefficient = BUOYANT_FORCE_COEFFICIENT,
            .smokeBuoyancyCoefficient = SMOKE_BUOYANCY_COEFFICIENT,
            .densityDissipationCoefficient = DENSITY_DISSIPATION_COEFFICIENT,
            .viscosityCoefficient = VISCOSITY_COEFFICIENT,
            .temperatureDiffusionCoefficient = TEMPERATURE_DIFFUSION_COEFFICIENT
        };
        memcpy(buffers.uniformBuffersMapped[currentFrame], &uni, sizeof(uni));
        vko->frameCount++;
        renderer.draw(currentFrame);
    }
}
