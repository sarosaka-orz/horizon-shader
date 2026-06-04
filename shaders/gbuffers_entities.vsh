#version 150

in vec3 vaPosition;
in vec2 vaUV0;
in ivec2 vaUV2;
in vec4 vaColor;
in vec3 vaNormal;

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;

out vec2 texCoord;
out vec2 lightMapCoord;
out vec4 vertexColor;
out vec3 viewPos;
out vec3 normal;

void main() {
    gl_Position = projectionMatrix * modelViewMatrix * vec4(vaPosition, 1.0);
    texCoord = vaUV0;
    lightMapCoord = vaUV2 * (1.0 / 256.0) + (1.0 / 32.0);
    vertexColor = vaColor;
    viewPos = (modelViewMatrix * vec4(vaPosition, 1.0)).xyz;
    normal = vaNormal;
}
