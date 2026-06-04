#version 150

uniform sampler2D colortex0;

in vec2 texCoord;
out vec4 fragColor;

// Reinhard tone mapping
vec3 toneMapReinhard(vec3 color) {
    return color / (color + vec3(1.0));
}

void main() {
    vec3 color = texture(colortex0, texCoord).rgb;

    // Tone mapping (HDR -> LDR, moved here from composite1 for correct pipeline order)
    color = toneMapReinhard(color);

    // Subtle vignette
    vec2 center = texCoord - 0.5;
    float vignette = 1.0 - dot(center, center) * 0.5;
    color *= vignette;

    fragColor = vec4(color, 1.0);
}
