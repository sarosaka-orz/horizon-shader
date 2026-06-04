#version 150

// Uniforms from Minecraft
uniform float worldTime;        // 0-24000 ticks
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 fogColor;
uniform vec3 skyColor;
uniform vec2 screenSize;

// Input from vertex shader
in vec4 starData;
in vec4 vSkyColor;     // renamed from skyColor to avoid conflict with uniform

// Output
out vec4 fragColor;

// Noise function for stars
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void main() {
    // Determine if this is a star (non-zero vertex color from Minecraft)
    float isStar = step(0.1, length(starData.rgb));

    if (isStar > 0.5) {
        // Render stars with twinkle effect
        float twinkle = 0.5 + 0.5 * sin(worldTime * 0.001 + hash(gl_FragCoord.xy) * 6.28);
        float brightness = starData.r * twinkle;

        // Stars are white with slight color variation
        vec3 starColor = vec3(brightness) * mix(vec3(1.0), vec3(0.8, 0.9, 1.0), hash(gl_FragCoord.yx));
        fragColor = vec4(starColor, brightness);
        return;
    }

    // Day/night cycle factor (0 = midnight, 1 = noon)
    float dayFactor = sin(worldTime / 12000.0 * 3.14159);
    dayFactor = clamp(dayFactor, 0.0, 1.0);

    // Sky gradient based on time of day
    vec3 dayTop = vec3(0.3, 0.55, 0.9);      // blue sky top
    vec3 dayBottom = vec3(0.6, 0.75, 1.0);    // lighter near horizon
    vec3 nightTop = vec3(0.0, 0.0, 0.05);     // dark night top
    vec3 nightBottom = vec3(0.02, 0.02, 0.08); // slightly lighter horizon
    vec3 sunsetColor = vec3(0.9, 0.4, 0.2);   // sunset tint

    // Sunset factor (peaks at sunrise/sunset)
    float sunsetFactor = pow(1.0 - abs(dayFactor - 0.5) * 2.0, 4.0);

    // Mix sky colors
    vec3 topColor = mix(nightTop, dayTop, dayFactor);
    vec3 bottomColor = mix(nightBottom, dayBottom, dayFactor);

    // Add sunset tint near horizon
    bottomColor = mix(bottomColor, sunsetColor, sunsetFactor * 0.5);

    // Apply gradient (using screen-space Y position)
    float gradientFactor = gl_FragCoord.y / screenSize.y;
    vec3 finalSky = mix(bottomColor, topColor, gradientFactor);

    fragColor = vec4(finalSky, 1.0);
}
