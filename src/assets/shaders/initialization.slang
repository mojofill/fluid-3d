import utils;

// do some 3d perlin noise
// alright my next step is to turn this into 3d smoke. that is, give it some velocity and pressure

[shader("compute")]
[numthreads(8, 8, 8)]
void main(uint3 dispatchThreadID: SV_DispatchThreadID) {
    int3 coord = int3(dispatchThreadID);
    int3 dims;
    densityImageWRITE.GetDimensions(dims.x, dims.y, dims.z);
    if (any(coord >= dims)) return;

    densityImageWRITE[coord] = 0;
    temperatureImageWRITE[coord] = 0;
    pressureMapWRITE[coord] = 0;

    // initialize velocity
    vxWRITE[coord] = 0;
    if (coord.x == dims.x - 1) vxWRITE[coord + int3(1,0,0)] = 0;

    vyWRITE[coord] = 0;
    if (coord.y == dims.y - 1) vyWRITE[coord + int3(0,1,0)] = 0;

    vzWRITE[coord] = 0;
    if (coord.z == dims.z - 1) vzWRITE[coord + int3(0,0,1)] = 0;

    // initialize solid map
    if (any(coord == int3(0)) || any(coord == dims - int3(1))) {
        solidMap[coord] = 1;
    }
    else {
        solidMap[coord] = 0;
    }
}
