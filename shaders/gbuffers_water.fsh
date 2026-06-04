#version 150

// Uniforms
uniform sampler2D gtexture;
uniform sampler2D lightmap;
uniform sampler2D depthtex0;       // scene depth
uniform sampler2D colortex0;       // scene color (for SSR)
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform vec3 sunPosition;
uniform float frameTimeCounter;
uniform vec2 screenSize;

// Input
in vec2 texCoord;
in vec2 lightMapCoord;
in vec4 vertexColor;
in vec3 viewPos;
in vec3 worldPos;
in vec3 normal;

// Output
out vec4 fragColor;

// Fresnel effect - more reflection at grazing angles
float fresnel(vec3 viewDir, vec3 normal, float power) {
    return pow(1.0 - max(dot(viewDir, normal), 0.0), power);
}

void main() {
    // Base water color
    vec3 waterColor = vec3(0.1, 0.3, 0.5);

    // Water thickness: compare water surface depth with terrain behind it
    float terrainDepth = texture(depthtex0, gl_FragCoord.xy / screenSize).r;
    float waterSurfDepth = gl_FragCoord.z;
    float linearTerrain = -1.0 / (gbufferProjection[3][2] * (2.0 * terrainDepth - 1.0) + gbufferProjection[2][2]);
    float linearWater = -1.0 / (gbufferProjection[3][2] * (2.0 * waterSurfDepth - 1.0) + gbufferProjection[2][2]);
    float thickness = linearTerrain - linearWater;
    float depthFactor = clamp(thickness * 0.3, 0.0, 1.0);
    waterColor = mix(waterColor, vec3(0.02, 0.05, 0.1), depthFactor);

    // Fake reflection using screen-space
    vec2 screenUV = gl_FragCoord.xy / screenSize;

    // Distort UV for wave effect
    float wave = sin(frameTimeCounter * 2.0 + worldPos.x * 3.0 + worldPos.z * 2.0) * 0.003;
    vec2 reflectUV = screenUV + vec2(wave, wave * 0.5);
    reflectUV = clamp(reflectUV, 0.0, 1.0);

    // Sample scene color for reflection
    vec3 reflectColor = texture(colortex0, reflectUV).rgb;

    // Fresnel - more reflection at grazing angles
    vec3 viewDir = normalize(-viewPos);
    vec3 norm = normalize(normal);
    float fresnelFactor = fresnel(viewDir, norm, 3.0);

    // Mix water color with reflection
    vec3 finalColor = mix(waterColor, reflectColor, fresnelFactor * 0.6);

    // Add specular highlight from sun
    vec3 sunDir = normalize(sunPosition);
    vec3 halfVec = normalize(viewDir + sunDir);
    float specular = pow(max(dot(norm, halfVec), 0.0), 128.0);
    finalColor += vec3(1.0, 0.9, 0.8) * specular * 0.5;

    // Apply lightmap
    vec3 light = texture(lightmap, lightMapCoord).rgb;
    finalColor *= light;

    // Water transparency
    float alpha = mix(0.6, 0.9, fresnelFactor);

    fragColor = vec4(finalColor, alpha);
}
