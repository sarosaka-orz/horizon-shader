#version 150

uniform sampler2D gtexture;
uniform sampler2D lightmap;
uniform sampler2D shadowtex0;      // shadow depth map
uniform mat4 shadowProjection;
uniform mat4 shadowModelView;
uniform vec3 sunPosition;
uniform float frameTimeCounter;

in vec2 texCoord;
in vec2 lightMapCoord;
in vec4 vertexColor;
in vec3 viewPos;
in vec3 worldNorm;

out vec4 fragColor;

void main() {
    vec4 texColor = texture(gtexture, texCoord);
    if (texColor.a < 0.1) discard;

    texColor *= vertexColor;
    vec3 light = texture(lightmap, lightMapCoord).rgb;

    // Simple shadow sampling: transform view position to shadow space
    vec4 shadowClipPos = shadowProjection * shadowModelView * vec4(viewPos, 1.0);
    vec3 shadowNDC = shadowClipPos.xyz / shadowClipPos.w;
    vec2 shadowUV = shadowNDC.xy * 0.5 + 0.5;
    float shadowDepth = texture(shadowtex0, shadowUV).r;
    float currentDepth = shadowNDC.z * 0.5 + 0.5;

    // Shadow factor: 1.0 = lit, 0.5 = in shadow (soften with bias)
    float shadowBias = 0.005;
    float inShadow = (currentDepth - shadowBias > shadowDepth) ? 0.5 : 1.0;

    // Apply shadow to sunlight component (lightmap.y = sky light)
    float skyLight = light.g;
    light *= mix(1.0, inShadow, skyLight);

    vec3 finalColor = texColor.rgb * light;
    fragColor = vec4(finalColor, texColor.a);
}
