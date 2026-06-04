#version 150

uniform sampler2D gtexture;
uniform sampler2D lightmap;
uniform vec4 entityColor;  // entity tint (damage flash, dye color, potion effects)

in vec2 texCoord;
in vec2 lightMapCoord;
in vec4 vertexColor;

out vec4 fragColor;

void main() {
    vec4 texColor = texture(gtexture, texCoord);
    if (texColor.a < 0.1) discard;

    texColor *= vertexColor;

    // Apply entity color tint (mix based on entityColor.a)
    texColor.rgb = mix(texColor.rgb, entityColor.rgb, entityColor.a);

    vec3 light = texture(lightmap, lightMapCoord).rgb;
    vec3 finalColor = texColor.rgb * light;

    fragColor = vec4(finalColor, texColor.a);
}
