#version 150

// Vertex attributes
in vec3 vaPosition;
in vec2 vaUV0;

// Iris/Minecraft uniforms
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;

// Output
out vec2 texCoord;

void main() {
    // In Iris shadow pass, modelViewMatrix IS shadowModelView, so we only use shadow matrices
    gl_Position = shadowProjection * shadowModelView * vec4(vaPosition, 1.0);
    texCoord = vaUV0;
}
