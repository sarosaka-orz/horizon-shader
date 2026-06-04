#version 150

// Vertex attributes
in vec3 vaPosition;
in vec2 vaUV0;

// Iris/Minecraft uniforms
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;

// Output
out vec2 texCoord;
out vec3 worldPos;

void main() {
    // Transform vertex to shadow camera space
    gl_Position = shadowProjection * shadowModelView * vec4(vaPosition, 1.0);

    // Pass texture coordinates for alpha testing
    texCoord = vaUV0;

    // Store world position for distance calculations
    worldPos = vaPosition;
}
