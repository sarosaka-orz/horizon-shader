#version 150

// Uniforms
uniform sampler2D gtexture;
uniform sampler2D lightmap;

// Input from vertex shader
in vec2 texCoord;
in vec2 lightMapCoord;
in vec4 vertexColor;
in vec3 viewPos;
in vec3 normal;

// Output
out vec4 fragColor;

void main() {
    // Sample block texture
    vec4 texColor = texture(gtexture, texCoord);

    // Alpha test
    if (texColor.a < 0.1) {
        discard;
    }

    // Apply vertex color (biome tinting for grass/leaves)
    texColor *= vertexColor;

    // Sample lightmap for ambient/block lighting
    vec3 light = texture(lightmap, lightMapCoord).rgb;

    // Apply lighting
    vec3 finalColor = texColor.rgb * light;

    fragColor = vec4(finalColor, texColor.a);
}
