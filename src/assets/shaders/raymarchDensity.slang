import utils;

static const float lightStepSizeRatio = 0.005;
static const float regularStepSizeRatio = 0.001;
static const float fastStepSizeRatio = 0.05;
static const float skipStepSizeRatio = 0.01;
static const float backStepSizeRatio = 0.01;
static const float densityThreshold = 0.0001;

// for now, can treat extinction as one across all three color channels. in future i want to separate extinction coefficients per channel
static const float3 extinctionCoefficient = 0.025;

static const float3 backgroundColor = float3(0.5, 0.8, 0.9);
// static const float3 backgroundColor = float3(1);
// static const float3 backgroundColor = float3(0);
static const float3 lightColor = float3(1);
// static const float3 cloudAlbedo = float3(0.75, 0.25, 0.10);
static const float3 cloudAlbedo = float3(1);

float3 marchToLight(float3 pos) {
    float3 sunPos = float3(0, 0, 200);
    sunPos = camera.pos.xyz;
    Ray ray = Ray(pos, normalize(sunPos - pos));
    float tmin, tmax;
    BoundingBox bb = { minXYZ.xyz, maxXYZ.xyz };
    if (!intersectBB(ray, bb, tmin, tmax)) {
        return 1;
    }

    float3 dims = maxXYZ.xyz - minXYZ.xyz;

    float t = max(0, tmin);
    pos += t * ray.dir;
    float stepSize = lightStepSizeRatio * min3(dims.x, dims.y, dims.z);

    float3 transmittance = 1;
    while (t < tmax) {
        float3 density = densityImageREAD.SampleLevel(linearSampler, (pos - minXYZ.xyz) / dims, 0).xyz;
        float3 stepExtinction = density * extinctionCoefficient * stepSize;
        float3 stepTransmittance = exp(-stepExtinction);
        transmittance *= stepTransmittance;
        if (all(transmittance < 0.01)) {
            break;
        }
        pos += stepSize * ray.dir;
        t += stepSize;
    }
    return transmittance;
}

[shader("compute")]
[numthreads(16, 16, 1)]
void main(uint3 dispatchThreadID : SV_DispatchThreadID) {
    int2 coord = int2(dispatchThreadID.xy);
    int2 imgSize;
    outputImage.GetDimensions(imgSize.x, imgSize.y);
    int3 dimensions;
    densityImageWRITE.GetDimensions(dimensions.x, dimensions.y, dimensions.z);

    if (any(coord >= imgSize)) return;

    Ray ray = createCameraRay(camera, coord, imgSize);
    BoundingBox bb = { minXYZ.xyz, maxXYZ.xyz };

    float4 color = float4(backgroundColor, 1);
    float tmin, tmax;
    if (intersectBB(ray, bb, tmin, tmax) && tmax > 0) {
        tmin = max(tmin, 0);
        float3 transmittance = 1;
        float3 scatteredLight = float3(0);
        float3 dims = maxXYZ.xyz - minXYZ.xyz;
        float minDim = min3(dims.x, dims.y, dims.z);

        float regularStepSize = (fast ? fastStepSizeRatio : regularStepSizeRatio) * minDim;
        float skipStepSize = skipStepSizeRatio * minDim;
        float backStepSize = backStepSizeRatio * minDim;

        // skip til pass threshold
        float stepSize = skipStepSize;

        float t = tmin;
        float3 p = ray.origin + tmin * ray.dir;

        while (t <= tmax) {
            float4 smokeData = densityImageREAD.SampleLevel(linearSampler, (p - minXYZ.xyz) / dims, 0);
            float density = smokeData.w;
            if (density < densityThreshold) {
                t += stepSize;
                p += ray.dir * stepSize;
                continue;
            }

            if (stepSize == skipStepSize) {
                t -= backStepSize;
                p -= backStepSize * ray.dir;
                stepSize = regularStepSize;
                continue;
            }

            float3 lightTransmittance = marchToLight(p);
            float3 incomingLight = lightTransmittance * lightColor;

            float3 smokeColor = smokeData.xyz;
            float temp = temperatureImageREAD.SampleLevel(linearSampler, (p - minXYZ.xyz) / dims, 0);
            smokeColor = lerp(float3(0, 0, 0.1), float3(1, 0.3, 0.2), temp / 250.0f);

            float3 stepExtinction = density * extinctionCoefficient * stepSize;
            float3 stepTransmittance = exp(-stepExtinction);

            float3 stepScatter = incomingLight * smokeColor * (1.0 - stepTransmittance); // what isnt transmitted is scattered (approximation)
            scatteredLight += transmittance * stepScatter; // accumulate scattered light
            transmittance *= stepTransmittance;

            if (any(transmittance < 0.01)) {
                break;
            }

            t += stepSize;
            p += stepSize * ray.dir;
        }

        color = float4(transmittance * backgroundColor + scatteredLight, 1);
    }

    outputImage[coord] = color;
}