#version 150

uniform sampler2D gtexture;
uniform sampler2D lightmap;
uniform sampler2D depthtex0;
uniform sampler2D colortex0;
uniform sampler2D shadowtex0;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 shadowProjection;
uniform mat4 shadowModelView;
uniform vec3 cameraPosition;
uniform vec3 sunPosition;
uniform float frameTimeCounter;
uniform vec2 screenSize;

in vec2 texCoord;
in vec2 lightMapCoord;
in vec4 vertexColor;
in vec3 viewPos;
in vec3 worldPos;
in vec3 normal;

out vec4 fragColor;

float fresnel(vec3 viewDir, vec3 norm, float power) {
    return pow(1.0 - max(dot(viewDir, norm), 0.0), power);
}

void main() {
    vec3 waterColor = vec3(0.1, 0.3, 0.5);

    // Water thickness using correct depth linearization
    float terrainDepth = texture(depthtex0, gl_FragCoord.xy / screenSize).r;
    float waterSurfDepth = gl_FragCoord.z;
    // Correct formula: -P[3][2] / (P[2][2] + ndc_z)
    float ndcTerrain = 2.0 * terrainDepth - 1.0;
    float ndcWater = 2.0 * waterSurfDepth - 1.0;
    float linearTerrain = -gbufferProjection[3][2] / (gbufferProjection[2][2] + ndcTerrain);
    float linearWater = -gbufferProjection[3][2] / (gbufferProjection[2][2] + ndcWater);
    float thickness = max(linearTerrain - linearWater, 0.0);
    float depthFactor = clamp(thickness * 0.15, 0.0, 1.0);
    waterColor = mix(waterColor, vec3(0.02, 0.05, 0.1), depthFactor);

    vec2 screenUV = gl_FragCoord.xy / screenSize;
    vec3 viewDir = normalize(-viewPos);
    vec3 norm = normalize(normal);

    // Refraction: distort UV based on animated normal for scene behind water
    float wave1 = sin(frameTimeCounter * 1.5 + worldPos.x * 2.0 + worldPos.z * 1.5) * 0.01;
    float wave2 = cos(frameTimeCounter * 2.0 + worldPos.x * 1.5 - worldPos.z * 2.0) * 0.008;
    vec2 refractUV = screenUV + vec2(wave1, wave2);
    refractUV = clamp(refractUV, 0.0, 1.0);
    vec3 refractColor = texture(colortex0, refractUV).rgb;

    // Reflection: distort UV in opposite direction
    float reflectWave = sin(frameTimeCounter * 2.0 + worldPos.x * 3.0 + worldPos.z * 2.0) * 0.003;
    vec2 reflectUV = screenUV + vec2(reflectWave, reflectWave * 0.5);
    reflectUV = clamp(reflectUV, 0.0, 1.0);
    vec3 reflectColor = texture(colortex0, reflectUV).rgb;

    // Fresnel blend between refraction and reflection
    float fresnelFactor = fresnel(viewDir, norm, 3.0);
    vec3 finalColor = mix(refractColor, reflectColor, fresnelFactor * 0.6);

    // Tint refraction with water color based on depth
    finalColor = mix(finalColor, waterColor, depthFactor * 0.5);

    // Specular highlight from sun
    vec3 sunDir = normalize(sunPosition);
    vec3 halfVec = normalize(viewDir + sunDir);
    float specular = pow(max(dot(norm, halfVec), 0.0), 128.0);
    finalColor += vec3(1.0, 0.9, 0.8) * specular * 0.5;

    // Shadow on water
    vec4 shadowClipPos = shadowProjection * shadowModelView * vec4(viewPos, 1.0);
    vec3 shadowNDC = shadowClipPos.xyz / shadowClipPos.w;
    vec2 shadowUV = shadowNDC.xy * 0.5 + 0.5;
    float shadowDepth = texture(shadowtex0, shadowUV).r;
    float currentDepth = shadowNDC.z * 0.5 + 0.5;
    float shadowBias = 0.005;
    float inShadow = (currentDepth - shadowBias > shadowDepth) ? 0.5 : 1.0;

    // Apply lightmap + shadow
    vec3 light = texture(lightmap, lightMapCoord).rgb;
    light *= mix(1.0, inShadow, light.g);
    finalColor *= light;

    float alpha = mix(0.6, 0.9, fresnelFactor);
    fragColor = vec4(finalColor, alpha);
}
