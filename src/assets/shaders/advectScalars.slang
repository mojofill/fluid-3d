import utils;

// in the future where density is just one field, this will no longer be necessary
// for now due to type mismatches (density = vec4), these will have to be two separate functions
void semiLagrangianAdvectDensities(int3 coord, Texture3D<vector<float>> fieldREAD, RWTexture3D<vector<float>> fieldWRITE) {
    if (!isSolid(coord, solidMap)) {
        float3 center = coord + 0.5;
        float3 v = velocityAt(center, linearSampler);
        int3 dimensions;
        fieldREAD.GetDimensions(dimensions.x, dimensions.y, dimensions.z);
        float3 previous = center - v * dt;
        float3 uvw = previous / float3(dimensions);
        // boundary conditions
        if (any(uvw < 0.0) || any(uvw >= 1.0)) {
            fieldWRITE[coord] = 0;
        }
        else {
            fieldWRITE[coord] = fieldREAD.SampleLevel(linearSampler, uvw, 0);
        }
    }
}

// in the future, density and temperature and all other scalars should be advected using this function
void semiLagrangianAdvectScalar(int3 coord, Texture3D<float> fieldREAD, RWTexture3D<float> fieldWRITE) {
    if (!isSolid(coord, solidMap)) {
        float3 center = coord + 0.5;
        float3 v = velocityAt(center, linearSampler);
        int3 dimensions;
        fieldREAD.GetDimensions(dimensions.x, dimensions.y, dimensions.z);
        float3 previous = center - v * dt;
        float3 uvw = previous / float3(dimensions);

        if (any(uvw < 0.0) || any(uvw >= 1.0)) {
            fieldWRITE[coord] = 0;
        }
        else {
            fieldWRITE[coord] = fieldREAD.SampleLevel(linearSampler, uvw, 0);
        }
    }
}

[shader("compute")]
[numthreads(8, 8, 8)]
void main(uint3 dispatchThreadID: SV_DispatchThreadID) {
    int3 coord = int3(dispatchThreadID);
    int3 dims;
    densityImageWRITE.GetDimensions(dims.x, dims.y, dims.z);
    if (any(coord >= dims)) return;

    copyPingToPing(coord, dims);

    // really i should remove multi colored smoke, thats just 4x the bandwidth for no reason
    // but it looks nice so far so whatever
    semiLagrangianAdvectDensities(coord, densityImageREAD, densityImageWRITE);
    semiLagrangianAdvectScalar(coord, temperatureImageREAD, temperatureImageWRITE);

    // outside scope of shader, but unnecessary to write a second shader to cool temperatures, more efficient to do here
    float temp = temperatureImageWRITE[coord];
    temperatureImageWRITE[coord] = temp - coolingCoefficient * (temp - ambientTemperature) * dt;

    // similarly, do smoke dissipation here
    float4 density = densityImageWRITE[coord];
    density.w -= densityDissipationCoefficient * density.w * dt;
    densityImageWRITE[coord] = density;

    // temperature diffusion
    temperatureImageWRITE[coord] = temperatureImageWRITE[coord] + temperatureDiffusionCoefficient * laplacian(temperatureImageWRITE, dims, coord) * dt;
}