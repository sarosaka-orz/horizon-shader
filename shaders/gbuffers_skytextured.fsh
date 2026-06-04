#version 150

uniform sampler2D gtexture;
uniform float worldTime;

in vec2 texCoord;
in vec4 vertexColor;

out vec4 fragColor;

void main() {
    vec4 texColor = texture(gtexture, texCoord);

    // Apply vertex color (cloud color from Minecraft)
    texColor *= vertexColor;

    // Adjust cloud opacity based on time of day
    float dayFactor = sin(worldTime / 12000.0 * 3.14159);
    dayFactor = clamp(dayFactor, 0.0, 1.0);

    // Clouds are more transparent at night
    texColor.a *= mix(0.3, 1.0, dayFactor);

    // Cloud color shifts with time
    vec3 nightCloudColor = vec3(0.1, 0.1, 0.15);
    texColor.rgb = mix(nightCloudColor, texColor.rgb, dayFactor);

    fragColor = texColor;
}
