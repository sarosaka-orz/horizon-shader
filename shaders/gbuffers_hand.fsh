#version 150

uniform sampler2D gtexture;
uniform sampler2D lightmap;

in vec2 texCoord;
in vec2 lightMapCoord;
in vec4 vertexColor;
in vec3 viewPos;
in vec3 normal;

out vec4 fragColor;

void main() {
    vec4 texColor = texture(gtexture, texCoord);
    if (texColor.a < 0.1) discard;

    texColor *= vertexColor;
    vec3 light = texture(lightmap, lightMapCoord).rgb;
    vec3 finalColor = texColor.rgb * light;

    fragColor = vec4(finalColor, texColor.a);
}
