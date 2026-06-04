#version 150

// Vertex attributes
in vec3 vaPosition;
in vec2 vaUV0;

// Iris/Minecraft uniforms
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform mat4 modelViewMatrix;

// Output
out vec2 texCoord;

void main() {
    // Transform vertex to shadow camera space (model -> world -> shadow)
    gl_Position = shadowProjection * shadowModelView * modelViewMatrix * vec4(vaPosition, 1.0);

    // Pass texture coordinates for alpha testing
    texCoord = vaUV0;
}
