#version 150

uniform sampler2D gtexture;

in vec2 texCoord;

void main() {
    vec4 texColor = texture(gtexture, texCoord);
    if (texColor.a < 0.1) discard;
    // Depth is written automatically — no color output needed
}
