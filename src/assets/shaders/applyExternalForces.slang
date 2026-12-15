import utils;

float laplacian(Texture3D<float> field, int3 coord) {
    float left   = field[coord - int3(1, 0, 0)];
    float back   = field[coord - int3(0, 1, 0)];
    float bottom = field[coord - int3(0, 0, 1)];
    float right  = field[coord + int3(1, 0, 0)];
    float front  = field[coord + int3(0, 1, 0)];
    float top    = field[coord + int3(0, 0, 1)];
    float center = field[coord];

    return (left + back + bottom + right + front + top - 6 * center);
}

[shader("compute")]
[numthreads(8, 8, 8)]
void main(uint3 dispatchThreadID: SV_DispatchThreadID) {
    int3 coord = int3(dispatchThreadID);
    int3 dims;
    densityImageWRITE.GetDimensions(dims.x, dims.y, dims.z);
    if (any(coord >= dims)) return;

    copyPingToPing(coord, dims);

    float vx = vxREAD[coord];
    float vy = vyREAD[coord];
    float vz = vzREAD[coord];

    float fx = 0;
    float fy = 0;
    float fz = 0;
    
    // gravity force
    fz -= g;

    // buoyancy force
    temperatureImageREAD.GetDimensions(dims.x, dims.y, dims.z);
    float temp = temperatureImageREAD.SampleLevel(linearSampler, (coord - float3(0, 0, 0.5)) / float3(dims), 0);
    float density = densityImageREAD.SampleLevel(linearSampler, (coord - float3(0, 0, 0.5)) / float3(dims), 0).w;
    float buoyantForce = buoyantForceCoefficient * (temp - ambientTemperature) - smokeBuoyancyCoefficient * density;
    fz += buoyantForce;

    // viscosity force
    // laplacian = second order derivative of vector field (velocity field)
    // viscosity = viscosityCoefficient * laplacian of velocity
    // compute laplacian for each velocity component individually

    fx += viscosityCoefficient * laplacian(vxREAD, coord);
    fy += viscosityCoefficient * laplacian(vyREAD, coord);
    fz += viscosityCoefficient * laplacian(vzREAD, coord);
    
    // apply net force
    vx += fx * dt;
    vy += fy * dt;
    vz += fz * dt;

    // store new velocities
    vxWRITE.Store(coord, vx);
    vyWRITE.Store(coord, vy);
    vzWRITE.Store(coord, vz);
}
