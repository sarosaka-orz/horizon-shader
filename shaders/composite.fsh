#version 150

// Uniforms
uniform sampler2D colortex0;       // scene color
uniform sampler2D depthtex0;       // scene depth
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform vec3 sunPosition;

// Input
in vec2 texCoord;

// Output
out vec4 fragColor;

// Volumetric light parameters
const int SAMPLES = 64;
const float DENSITY = 0.8;
const float EXPOSURE = 0.3;

// Volumetric light calculation
vec3 volumetricLight(vec2 uv, float depth) {
    // Project sun position to screen space
    vec4 sunClipPos = gbufferProjection * vec4(sunPosition, 1.0);
    vec2 sunScreenPos = sunClipPos.xy / sunClipPos.w * 0.5 + 0.5;

    // Skip if sun is behind camera (negative w = behind) or far off screen
    if (sunClipPos.w <= 0.0 || sunScreenPos.x < -0.5 || sunScreenPos.x > 1.5 || sunScreenPos.y < -0.5 || sunScreenPos.y > 1.5) {
        return vec3(0.0);
    }

    // Ray from pixel to sun
    vec2 deltaUV = (sunScreenPos - uv) / float(SAMPLES);

    vec3 accum = vec3(0.0);

    for (int i = 0; i < SAMPLES; i++) {
        vec2 sampleUV = uv + deltaUV * float(i);

        // Check bounds
        if (sampleUV.x < 0.0 || sampleUV.x > 1.0 || sampleUV.y < 0.0 || sampleUV.y > 1.0) {
            continue;
        }

        float sampleDepth = texture(depthtex0, sampleUV).r;

        // Only accumulate if sample is in front of scene (sky)
        if (sampleDepth > 0.9999) {
            accum += vec3(1.0);
        }
    }

    accum /= float(SAMPLES);

    // Apply sun color (warm yellow)
    vec3 sunColor = vec3(1.0, 0.9, 0.7);
    return accum * sunColor * EXPOSURE * DENSITY;
}

// Simple SSAO approximation
float ssao(vec2 uv, float depth) {
    if (depth > 0.9999) return 1.0; // Skip sky

    float ao = 0.0;
    float radius = 0.01;

    // Sample neighboring pixels for depth comparison
    for (int i = 0; i < 8; i++) {
        float angle = float(i) * 0.78539816339; // pi/4
        vec2 offset = vec2(cos(angle), sin(angle)) * radius;
        vec2 sampleUV = uv + offset;

        // Bounds check to avoid sampling outside screen
        if (sampleUV.x < 0.0 || sampleUV.x > 1.0 || sampleUV.y < 0.0 || sampleUV.y > 1.0) continue;

        float neighborDepth = texture(depthtex0, sampleUV).r;

        // Only occlude if neighbor is close in depth (prevents halos at depth discontinuities)
        float depthDiff = depth - neighborDepth;
        if (depthDiff > 0.0 && depthDiff < 0.005) {
            ao += smoothstep(0.0, 0.005, depthDiff);
        }
    }

    ao /= 8.0;
    return 1.0 - ao * 0.5;
}

void main() {
    vec3 color = texture(colortex0, texCoord).rgb;
    float depth = texture(depthtex0, texCoord).r;

    // Apply SSAO first (occlusion should not affect atmospheric light)
    float ao = ssao(texCoord, depth);
    color *= ao;

    // Apply volumetric light (only to non-sky pixels)
    if (depth < 0.9999) {
        vec3 vl = volumetricLight(texCoord, depth);
        color += vl;
    }

    fragColor = vec4(color, 1.0);
}
