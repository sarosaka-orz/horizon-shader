#version 150

// Vertex attributes
in vec3 vaPosition;
in vec2 vaUV0;
in ivec2 vaUV2;       // lightmap coordinates
in vec4 vaColor;
in vec3 vaNormal;

// Iris/Minecraft uniforms
uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;

// Outputs to fragment shader
out vec2 texCoord;
out vec2 lightMapCoord;
out vec4 vertexColor;
out vec3 viewPos;
out vec3 normal;

// Wind animation
vec3 applyWind(vec3 worldPos, vec3 position, float strength) {
    // Only apply wind to upper vertices (plants sway from base)
    float height = position.y;

    // Wind displacement using sine waves
    float windX = sin(frameTimeCounter * 2.0 + worldPos.x * 0.5 + worldPos.z * 0.3) * strength;
    float windZ = sin(frameTimeCounter * 1.5 + worldPos.x * 0.3 + worldPos.z * 0.5) * strength * 0.7;

    // Scale by height (base stays still, top moves more)
    windX *= height * 0.5;
    windZ *= height * 0.5;

    return vec3(windX, 0.0, windZ);
}

void main() {
    // Correct world position calculation
    vec3 viewPosRaw = (modelViewMatrix * vec4(vaPosition, 1.0)).xyz;
    vec3 worldPos = (gbufferModelViewInverse * vec4(viewPosRaw, 1.0)).xyz + cameraPosition;

    // Apply wind to plant blocks
    vec3 displacedPosition = vaPosition;

    // Simple heuristic: if the normal points up and vertex is above origin, apply wind
    if (vaNormal.y > 0.5 && vaPosition.y > 0.0) {
        displacedPosition += applyWind(worldPos, vaPosition, 0.3);
    }

    // Transform to clip space
    gl_Position = projectionMatrix * modelViewMatrix * vec4(displacedPosition, 1.0);

    // Pass data to fragment shader
    texCoord = vaUV0;
    lightMapCoord = vaUV2 * (1.0 / 256.0) + (1.0 / 32.0);  // Convert lightmap to 0-1 range
    vertexColor = vaColor;
    viewPos = (modelViewMatrix * vec4(displacedPosition, 1.0)).xyz;
    normal = vaNormal;
}
