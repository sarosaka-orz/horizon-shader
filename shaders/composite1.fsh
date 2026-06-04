#version 150

uniform sampler2D colortex0;       // scene color
uniform sampler2D depthtex0;
uniform vec2 screenSize;

in vec2 texCoord;
out vec4 fragColor;

// Bloom parameters
const float BLOOM_THRESHOLD = 0.8;
const float BLOOM_STRENGTH = 0.04;
const int BLUR_SIZE = 4;

// Extract bright pixels
vec3 extractBright(vec3 color) {
    float brightness = dot(color, vec3(0.2126, 0.7152, 0.0722));
    return color * max(brightness - BLOOM_THRESHOLD, 0.0);
}

// Gaussian blur for bloom
vec3 blur(vec2 uv) {
    vec3 sum = vec3(0.0);
    float totalWeight = 0.0;

    for (int x = -BLUR_SIZE; x <= BLUR_SIZE; x++) {
        for (int y = -BLUR_SIZE; y <= BLUR_SIZE; y++) {
            vec2 offset = vec2(float(x), float(y)) / screenSize;
            float weight = exp(-float(x*x + y*y) / (2.0 * float(BLUR_SIZE * BLUR_SIZE) / 4.0));
            sum += extractBright(texture(colortex0, uv + offset).rgb) * weight;
            totalWeight += weight;
        }
    }

    return sum / totalWeight;
}

// Reinhard tone mapping
vec3 toneMapReinhard(vec3 color) {
    return color / (color + vec3(1.0));
}

void main() {
    vec3 color = texture(colortex0, texCoord).rgb;

    // Add bloom
    vec3 bloomColor = blur(texCoord);
    color += bloomColor * BLOOM_STRENGTH;

    // Apply tone mapping (convert HDR to LDR)
    color = toneMapReinhard(color);

    fragColor = vec4(color, 1.0);
}
