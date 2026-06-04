#version 150

uniform sampler2D colortex0;

in vec2 texCoord;
out vec4 fragColor;

void main() {
    vec3 color = texture(colortex0, texCoord).rgb;

    // Gamma correction (linear to sRGB)
    color = pow(color, vec3(1.0 / 2.2));

    // Subtle vignette
    vec2 center = texCoord - 0.5;
    float vignette = 1.0 - dot(center, center) * 0.5;
    color *= vignette;

    fragColor = vec4(color, 1.0);
}
