import utils;

void semiLagrangianAdvectVelocities(in int3 coord) {
    vxWRITE.Store(coord, vxREAD[coord]);
    vyWRITE.Store(coord, vyREAD[coord]);
    vzWRITE.Store(coord, vzREAD[coord]);

    // gotta do manual trilinear interpolation of all 6 faces
    // x velocities
    if (!isSolid(coord - int3(1, 0, 0), solidMap) && !isSolid(coord, solidMap)) {
        // find center of left face
        float3 leftFace = float3(coord) + float3(0, 0.5, 0.5);
        float3 vel = velocityAt(leftFace, linearSampler);
        float3 prevPos = leftFace - vel * dt;
        vxWRITE.Store(coord, sampleVx(prevPos, linearSampler, vxREAD));
    }
    else {
        vxWRITE.Store(coord, 0.0);
    }

    // y velocities
    if (!isSolid(coord - int3(0, 1, 0), solidMap) && !isSolid(coord, solidMap)) {
        // find center of back face
        float3 backFace = float3(coord) + float3(0.5, 0, 0.5);
        float3 vel = velocityAt(backFace, linearSampler);
        float3 prevPos = backFace - vel * dt;
        vyWRITE.Store(coord, sampleVy(prevPos, linearSampler, vyREAD));
    }
    else {
        vyWRITE.Store(coord, 0.0);
    }

    // z velocities
    if (!isSolid(coord - int3(0, 0, 1), solidMap) && !isSolid(coord, solidMap)) {
        // find center of bottom face
        float3 bottomFace = float3(coord) + float3(0.5, 0.5, 0);
        float3 vel = velocityAt(bottomFace, linearSampler);
        float3 prevPos = bottomFace - vel * dt;
        vzWRITE.Store(coord, sampleVz(prevPos, linearSampler, vzREAD));
    }
    else {
        vzWRITE.Store(coord, 0.0);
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

    // skip boundary cells
    if (coord.x == dims.x - 1 || coord.y == dims.y - 1 || coord.z == dims.z - 1 || coord.x == 0 || coord.y == 0 || coord.z == 0) return;

    // do semi lagrangian advection
    semiLagrangianAdvectVelocities(coord);
}
