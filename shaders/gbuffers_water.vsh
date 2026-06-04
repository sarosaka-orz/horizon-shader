#version 150

// Vertex attributes
in vec3 vaPosition;
in vec2 vaUV0;
in ivec2 vaUV2;
in vec4 vaColor;
in vec3 vaNormal;

// Uniforms
uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;

// Outputs
out vec2 texCoord;
out vec2 lightMapCoord;
out vec4 vertexColor;
out vec3 viewPos;
out vec3 worldPos;
out vec3 normal;

void main() {
    // Correct world position: transform from model space through inverse model-view to get world offset
    vec3 viewPosRaw = (modelViewMatrix * vec4(vaPosition, 1.0)).xyz;
    worldPos = (gbufferModelViewInverse * vec4(viewPosRaw, 1.0)).xyz + cameraPosition;

    // Animate water surface with sine waves
    vec3 pos = vaPosition;
    pos.y += sin(frameTimeCounter * 1.5 + worldPos.x * 0.8 + worldPos.z * 0.6) * 0.02;
    pos.y += sin(frameTimeCounter * 2.0 + worldPos.x * 0.5 - worldPos.z * 0.4) * 0.015;

    gl_Position = projectionMatrix * modelViewMatrix * vec4(pos, 1.0);

    texCoord = vaUV0;
    lightMapCoord = vaUV2 * (1.0 / 256.0) + (1.0 / 32.0);
    vertexColor = vaColor;
    viewPos = (modelViewMatrix * vec4(pos, 1.0)).xyz;
    normal = mat3(modelViewMatrix) * vaNormal;
}
