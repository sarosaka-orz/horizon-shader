#version 150

// Uniforms
uniform sampler2D gtexture;

// Input from vertex shader
in vec2 texCoord;
in vec3 worldPos;

// Output
out vec4 fragColor;

void main() {
    // Sample the texture for alpha testing (transparent blocks shouldn't cast shadows)
    vec4 texColor = texture(gtexture, texCoord);

    // Alpha test - discard transparent pixels
    if (texColor.a < 0.1) {
        discard;
    }

    // Shadow depth is automatically written by OpenGL
    // We just need to output something (the depth buffer handles the rest)
    fragColor = vec4(vec3(gl_FragCoord.z), 1.0);
}
