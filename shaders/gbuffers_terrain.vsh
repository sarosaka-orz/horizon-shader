#version 150

in vec3 vaPosition;
in vec2 vaUV0;
in ivec2 vaUV2;
in vec4 vaColor;
in vec3 vaNormal;
in vec3 mc_Entity;

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;

out vec2 texCoord;
out vec2 lightMapCoord;
out vec4 vertexColor;
out vec3 viewPos;
out vec3 worldNorm;

vec3 applyWind(vec3 worldPos, vec3 position, float strength) {
    float height = position.y;
    float windX = sin(frameTimeCounter * 2.0 + worldPos.x * 0.5 + worldPos.z * 0.3) * strength;
    float windZ = sin(frameTimeCounter * 1.5 + worldPos.x * 0.3 + worldPos.z * 0.5) * strength * 0.7;
    windX *= height * 0.5;
    windZ *= height * 0.5;
    return vec3(windX, 0.0, windZ);
}

void main() {
    vec3 viewPosRaw = (modelViewMatrix * vec4(vaPosition, 1.0)).xyz;
    vec3 worldPos = (gbufferModelViewInverse * vec4(viewPosRaw, 1.0)).xyz + cameraPosition;

    vec3 displacedPosition = vaPosition;

    // Wind for all plant-type blocks
    float blockId = mc_Entity.x;
    bool isPlant = (blockId == 18.0 ||  // leaves
                    blockId == 31.0 ||  // short grass
                    blockId == 37.0 ||  // dandelion
                    blockId == 38.0 ||  // flowers
                    blockId == 175.0 || // tall grass / double plants
                    blockId == 106.0 || // vine
                    blockId == 83.0 ||  // sugar cane
                    blockId == 59.0 ||  // wheat
                    blockId == 141.0 || // carrots
                    blockId == 142.0 || // potatoes
                    blockId == 207.0 || // beetroot
                    blockId == 244.0);  // chorus plant
    if (isPlant) {
        displacedPosition += applyWind(worldPos, vaPosition, 0.3);
    }

    gl_Position = projectionMatrix * modelViewMatrix * vec4(displacedPosition, 1.0);

    texCoord = vaUV0;
    lightMapCoord = vaUV2 * (1.0 / 256.0) + (1.0 / 32.0);
    vertexColor = vaColor;
    viewPos = (modelViewMatrix * vec4(displacedPosition, 1.0)).xyz;
    worldNorm = vaNormal;
}
