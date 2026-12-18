import utils;

[shader("compute")]
[numthreads(8, 8, 8)]
void main(uint3 dispatchThreadID: SV_DispatchThreadID) {
    int3 coord = int3(dispatchThreadID);
    int3 dims;
    densityImageWRITE.GetDimensions(dims.x, dims.y, dims.z);
    if (any(coord >= dims)) return;

    copyPingToPing(coord, dims);

    float3 m = minXYZ.xyz;
    float3 M = maxXYZ.xyz;

    float3 p = coord - 0.5 * float3(dims);
    float3 low;
    float3 high;

    // persist density
    float s = 10;
    low = float3(-s, -s, m.z + 2);
    high = float3(s, s, m.z + 30);

    float3 c1 = float3(1, 1, 1);
    float3 c2 = float3(1, 1, 1);
    float3 c3 = float3(1, 1, 1);
    float3 c4 = float3(1, 1, 1);

    float d = 10;

    if (all(p > low) && all(p < high)) {
        float mx = 0.5 * (low + high).x;
        float my = 0.5 * (low + high).y;
        float3 c = float3(0);
        if (p.x < mx && p.y < my) c = c1;
        else if (p.x < mx && p.y >= my) c = c2;
        else if (p.x >= mx && p.y < my) c = c3;
        else c = c4;
        for (int i = -1; i <= 1; i += 2) {
            densityImageWRITE[coord] = float4(c, d);
        }
    }

    // persist temperature
    low = float3(-s, -s, m.z + 2);
    high = float3(s, s, m.z + 30);

    if (all(p > low) && all(p < high)) {
        temperatureImageWRITE[coord] = 1000.0f;
    }

    // s = 10;
    // float k = 70;
    // for (int y = -1; y <= 1; y += 2) {
    //     for (int x = -1; x <= 1; x += 2) {
    //         low = float3(-s + x * k, -s + y * k, M.z - 30);
    //         high = float3(s + x * k, s + y * k, M.z);
    //         if (all(p > low) && all(p < high)) {
    //             temperatureImageWRITE[coord] = 0.0f;
    //         }
    //     }
    // }
}