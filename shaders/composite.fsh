#version 150

// Uniforms
uniform sampler2D colortex0;       // scene color
uniform sampler2D depthtex0;       // scene depth
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform vec3 sunPosition;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;
uniform vec3 fogColor;

// Input
in vec2 texCoord;

// Output
out vec4 fragColor;

// Volumetric light parameters
const int SAMPLES = 64;
const float DENSITY = 0.8;
const float EXPOSURE = 0.3;

// Reconstruct world position from depth
vec3 reconstructWorldPos(vec2 uv, float depth) {
    vec4 clipPos = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos = gbufferProjectionInverse * clipPos;
    viewPos /= viewPos.w;
    return viewPos.xyz;
}

// Volumetric light calculation
vec3 volumetricLight(vec2 uv, float depth) {
    // Project sun position to screen space
    vec4 sunClipPos = gbufferProjection * vec4(sunPosition, 1.0);
    vec2 sunScreenPos = sunClipPos.xy / sunClipPos.w * 0.5 + 0.5;

    // Ray from pixel to sun
    vec2 deltaUV = (sunScreenPos - uv) / float(SAMPLES);
    float stepSize = length(deltaUV);

    vec3 accum = vec3(0.0);
    float currentDepth = 0.0;

    for (int i = 0; i < SAMPLES; i++) {
        vec2 sampleUV = uv + deltaUV * float(i);

        // Check bounds
        if (sampleUV.x < 0.0 || sampleUV.x > 1.0 || sampleUV.y < 0.0 || sampleUV.y > 1.0) {
            continue;
        }

        float sampleDepth = texture(depthtex0, sampleUV).r;

        // Only accumulate if sample is in front of scene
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
        float neighborDepth = texture(depthtex0, uv + offset).r;

        // If neighbor is closer, it's occluding
        if (neighborDepth < depth) {
            ao += 1.0;
        }
    }

    ao /= 8.0;
    return 1.0 - ao * 0.5;
}

void main() {
    vec3 color = texture(colortex0, texCoord).rgb;
    float depth = texture(depthtex0, texCoord).r;

    // Apply volumetric light (only to non-sky pixels)
    if (depth < 0.9999) {
        vec3 vl = volumetricLight(texCoord, depth);
        color += vl;
    }

    // Apply SSAO
    float ao = ssao(texCoord, depth);
    color *= ao;

    fragColor = vec4(color, 1.0);
}
