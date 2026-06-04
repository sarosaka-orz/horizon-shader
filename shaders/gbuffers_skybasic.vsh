#version 150

// Iris-provided attributes
in vec3 vaPosition;
in vec4 vaColor;

// Iris-provided uniforms
uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;

// Outputs to fragment shader
out vec4 starData;      // star brightness from vertex color
out vec4 vSkyColor;     // renamed from skyColor to avoid conflict with uniform

void main() {
    gl_Position = projectionMatrix * modelViewMatrix * vec4(vaPosition, 1.0);

    // Pass star data (stars have non-zero vertex color)
    starData = vaColor;

    // Default sky color
    vSkyColor = vaColor;
}
