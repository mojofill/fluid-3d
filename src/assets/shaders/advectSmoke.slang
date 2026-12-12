import utils;

void semiLagrangianAdvectDensities(int3 coord) {
    if (!isSolid(coord, solidMap)) {
        float3 v = velocityAt(coord + 0.5, linearSampler, vxREAD, vyREAD, vzREAD);
        int3 dimensions;
        densityImageREAD.GetDimensions(dimensions.x, dimensions.y, dimensions.z);
        densityImageWRITE[coord] = densityImageREAD.SampleLevel(linearSampler, (coord + 0.5 - v * dt) / float3(dimensions), 0);
    }
}

[shader("compute")]
[numthreads(8, 8, 8)]
void main(uint3 dispatchThreadID: SV_DispatchThreadID) {
    int3 coord = int3(dispatchThreadID);
    int3 dims;
    densityImageWRITE.GetDimensions(dims.x, dims.y, dims.z);
    if (any(coord >= dims)) return;

    densityImageWRITE[coord] = densityImageREAD[coord];
    vxWRITE[coord] = vxREAD[coord];
    vyWRITE[coord] = vyREAD[coord];
    vzWRITE[coord] = vzREAD[coord];
    pressureMapWRITE[coord] = pressureMapREAD[coord];

    if (coord.x == dims.x - 1) vxWRITE[coord + int3(1, 0, 0)] = vxREAD[coord + int3(1, 0, 0)];
    if (coord.y == dims.y - 1) vyWRITE[coord + int3(0, 1, 0)] = vyREAD[coord + int3(0, 1, 0)];
    if (coord.z == dims.z - 1) vzWRITE[coord + int3(0, 0, 1)] = vzREAD[coord + int3(0, 0, 1)];

    // do semi lagrangian advection
    semiLagrangianAdvectDensities(coord);
}