module utils;

[[vk::binding(0, 0)]]
public cbuffer UniformBuffer {
    public Camera camera;
    public float4 minXYZ;
    public float4 maxXYZ;
    public uint32_t frameCount;
    public float g;
    public float dt;
    public float weightSOR;
    public float density;
    public bool fast;
    public float coolingCoefficient;
    public float ambientTemperature;
    public float buoyantForceCoefficient;
    public float smokeBuoyancyCoefficient;
    public float densityDissipationCoefficient;
    public float viscosityCoefficient;
    public float temperatureDiffusionCoefficient;
};

[[vk::binding(1, 0)]]
[[vk::image_format("rgba32f")]]
public RWTexture2D<float4> outputImage;

[[vk::binding(2, 0)]]
[[vk::image_format("rgba16f")]]
public Texture3D<float4> densityImageREAD;

[[vk::binding(3, 0)]]
[[vk::image_format("rgba16f")]]
public RWTexture3D<float4> densityImageWRITE;

[[vk::binding(4, 0)]]
[[vk::image_format("r32f")]]
public Texture3D<float> vxREAD;

[[vk::binding(5, 0)]]
[[vk::image_format("r32f")]]
public Texture3D<float> vyREAD;

[[vk::binding(6, 0)]]
[[vk::image_format("r32f")]]
public Texture3D<float> vzREAD;

[[vk::binding(7, 0)]]
[[vk::image_format("r32f")]]
public RWTexture3D<float> vxWRITE;

[[vk::binding(8, 0)]]
[[vk::image_format("r32f")]]
public RWTexture3D<float> vyWRITE;

[[vk::binding(9, 0)]]
[[vk::image_format("r32f")]]
public RWTexture3D<float> vzWRITE;

[[vk::binding(10, 0)]]
public SamplerState linearSampler;

[[vk::binding(11, 0)]]
[[vk::image_format("r8ui")]]
public RWTexture3D<uint> solidMap;

[[vk::binding(12, 0)]]
[[vk::image_format("r32f")]]
public RWTexture3D<float> pressureMapREAD;

[[vk::binding(13, 0)]]
[[vk::image_format("r32f")]]
public RWTexture3D<float> pressureMapWRITE;

[[vk::binding(14, 0)]]
[[vk::image_format("r32f")]]
public Texture3D<float> temperatureImageREAD;

[[vk::binding(15, 0)]]
[[vk::image_format("r32f")]]
public RWTexture3D<float> temperatureImageWRITE;

public const static float fov = 1.5707963268 * 0.9f;

public struct Camera {
    public float4 pos;
    public float4 forward;
    public float4 right;
    public float4 up;
};

public struct Ray {
    public float3 origin;
    public float3 dir;
};

public struct BoundingBox {
    public float3 minXYZ;
    public float3 maxXYZ;
};

public struct Face {
    public int3 low;
    public int3 high;
};

public bool inFace(Face face, int3 point) {
    return all(face.low <= point) && all(point <= face.high);
}

// can probably improve this, but doesnt matter for now
public bool intersectBB(Ray ray, BoundingBox bb, out float tmin, out float tmax) {
    ray.dir = normalize(ray.dir);
    tmin = (bb.minXYZ.x - ray.origin.x) / ray.dir.x;
    tmax = (bb.maxXYZ.x - ray.origin.x) / ray.dir.x;

    if (tmin > tmax) {
        float temp = tmin;
        tmin = tmax;
        tmax = temp;
    }

    float tymin = (bb.minXYZ.y - ray.origin.y) / ray.dir.y;
    float tymax = (bb.maxXYZ.y - ray.origin.y) / ray.dir.y;

    if (tymin > tymax) {
        float temp = tymin;
        tymin = tymax;
        tymax = temp;
    }

    float tzmin = (bb.minXYZ.z - ray.origin.z) / ray.dir.z;
    float tzmax = (bb.maxXYZ.z - ray.origin.z) / ray.dir.z;

    if (tzmin > tzmax) {
        float temp = tzmin;
        tzmin = tzmax;
        tzmax = temp;
    }

    if (tmin > tymax || tymin > tmax) return false;

    if (tymin > tmin) tmin = tymin;
    if (tymax < tmax) tmax = tymax;

    if (tmin > tzmax || tzmin > tmax) return false;

    if (tzmin > tmin) tmin = tzmin;
    if (tzmax < tmax) tmax = tzmax;

    return true;
}

public Ray createCameraRay(in Camera camera, in int2 coord, in int2 imgSize) {
    float2 uv = float2(
        (coord.x + 0.5) / float(imgSize.x) * 2 - 1,
        1 - (coord.y + 0.5) / float(imgSize.y) * 2
    );

    float k = tan(fov * 0.5);
    uv.x *= k * imgSize.x / float(imgSize.y);
    uv.y *= k;

    float3 worldDir =
        camera.right.xyz * uv.x +
        camera.forward.xyz +
        camera.up.xyz * uv.y;

    worldDir = normalize(worldDir);

    return Ray(camera.pos.xyz, worldDir);
}

public float sampleVx(float3 p, SamplerState linearSampler, Texture3D<float> vxREAD) {
    int3 dims;
    vxREAD.GetDimensions(dims.x, dims.y, dims.z);
    float3 uvw = (p + float3(0.5, 0.0, 0.0)) / float3(dims); // vx has one more cell on x axis, thus need to add 0.5 cell more to proper interpolation
    return vxREAD.SampleLevel(linearSampler, uvw, 0);
}

public float sampleVy(float3 p, SamplerState linearSampler, Texture3D<float> vyREAD) {
    int3 dims;
    vyREAD.GetDimensions(dims.x, dims.y, dims.z);
    float3 uvw = (p + float3(0.0, 0.5, 0.0)) / float3(dims);
    return vyREAD.SampleLevel(linearSampler, uvw, 0);
}

public float sampleVz(float3 p, SamplerState linearSampler, Texture3D<float> vzREAD) {
    int3 dims;
    vzREAD.GetDimensions(dims.x, dims.y, dims.z);
    float3 uvw = (p + float3(0.0, 0.0, 0.5)) / float3(dims);
    return vzREAD.SampleLevel(linearSampler, uvw, 0);
}

public float3 velocityAt(float3 p, SamplerState linearSampler) {
    return float3(
        sampleVx(p, linearSampler, vxREAD),
        sampleVy(p, linearSampler, vyREAD),
        sampleVz(p, linearSampler, vzREAD)
    );
}

public bool isSolid(int3 coord, RWTexture3D<uint> solidMap) {
    int3 dims;
    solidMap.GetDimensions(dims.x, dims.y, dims.z);
    // boundary resolution
    if (any(coord < 0) || any(coord >= dims)) {
        // leave everything else open, only allow the solid map to affect things
        return false;
    }
    else return solidMap[coord] == 1;
}

public float getPressure(int3 p, RWTexture3D<float> pressureMapREAD) {
    int3 dims;
    pressureMapREAD.GetDimensions(dims.x, dims.y, dims.z);
    return any(p < 0) || any(p >= dims) ? 0 : pressureMapREAD[p];
}

public void copyPingToPing(int3 coord, int3 dims) {
    densityImageWRITE[coord] = densityImageREAD[coord];
    vxWRITE[coord] = vxREAD[coord];
    vyWRITE[coord] = vyREAD[coord];
    vzWRITE[coord] = vzREAD[coord];
    pressureMapWRITE[coord] = pressureMapREAD[coord];
    temperatureImageWRITE[coord] = temperatureImageREAD[coord];

    if (coord.x == dims.x - 1) vxWRITE[coord + int3(1, 0, 0)] = vxREAD[coord + int3(1, 0, 0)];
    if (coord.y == dims.y - 1) vyWRITE[coord + int3(0, 1, 0)] = vyREAD[coord + int3(0, 1, 0)];
    if (coord.z == dims.z - 1) vzWRITE[coord + int3(0, 0, 1)] = vzREAD[coord + int3(0, 0, 1)];
}

public float laplacian(RWTexture3D<float> field, int3 dims, int3 coord) {
    int flowLeft   = any(coord + int3(-1, 0, 0) < 0) || any(coord + int3(-1, 0, 0) >= dims) ? 0 : 1;
    int flowBack   = any(coord + int3(0, -1, 0) < 0) || any(coord + int3(0, -1, 0) >= dims) ? 0 : 1;
    int flowBottom = any(coord + int3(0, 0, -1) < 0) || any(coord + int3(0, 0, -1) >= dims) ? 0 : 1;
    int flowRight  = any(coord + int3(1, 0, 0) < 0) || any(coord + int3(1, 0, 0) >= dims) ? 0 : 1;
    int flowFront  = any(coord + int3(0, 1, 0) < 0) || any(coord + int3(0, 1, 0) >= dims) ? 0 : 1;
    int flowTop    = any(coord + int3(0, 0, 1) < 0) || any(coord + int3(0, 0, 1) >= dims) ? 0 : 1;

    float left   = field[coord - int3(1, 0, 0)];
    float back   = field[coord - int3(0, 1, 0)];
    float bottom = field[coord - int3(0, 0, 1)];
    float right  = field[coord + int3(1, 0, 0)];
    float front  = field[coord + int3(0, 1, 0)];
    float top    = field[coord + int3(0, 0, 1)];
    float center = field[coord];

    int flow = flowBack + flowBottom + flowFront + flowLeft + flowRight + flowTop;

    return
        flowLeft * left +
        flowBack * back +
        flowBottom * bottom +
        flowRight * right +
        flowFront * front +
        flowTop * top -
        flow * center;
}
