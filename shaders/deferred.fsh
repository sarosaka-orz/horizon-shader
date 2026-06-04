#version 150

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjectionInverse;
uniform vec3 fogColor;
uniform vec3 cameraPosition;
uniform float far;

in vec2 texCoord;
out vec4 fragColor;

vec3 reconstructViewPos(vec2 uv, float depth) {
    vec4 clipPos = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos = gbufferProjectionInverse * clipPos;
    return viewPos.xyz / viewPos.w;
}

void main() {
    vec3 color = texture(colortex0, texCoord).rgb;
    float depth = texture(depthtex0, texCoord).r;

    // Skip fog for sky
    if (depth > 0.9999) {
        fragColor = vec4(color, 1.0);
        return;
    }

    // Reconstruct view-space position
    vec3 viewPos = reconstructViewPos(texCoord, depth);
    float dist = length(viewPos);

    // Distance fog
    float fogFactor = 1.0 - exp(-dist * 0.005);
    fogFactor = clamp(fogFactor, 0.0, 1.0);

    // Height fog using world-space Y (camera height aware)
    float worldY = viewPos.y + cameraPosition.y;
    float heightFog = clamp(exp(-worldY * 0.05), 0.0, 1.0) * 0.3;

    // Combine fog
    float totalFog = max(fogFactor, heightFog);
    color = mix(color, fogColor, totalFog);

    fragColor = vec4(color, 1.0);
}
