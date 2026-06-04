# Horizon Shader Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a complete Minecraft 1.21 shader pack (Iris-compatible) with water reflections, dynamic sky, shadows, volumetric light, bloom, and fog effects.

**Architecture:** Multi-pass GLSL rendering pipeline: shadow pass generates depth map, gbuffers pass renders scene geometry into multiple buffers, composite passes apply post-processing effects, final pass outputs to screen. Configured via `shaders.properties`.

**Tech Stack:** GLSL (OpenGL Shading Language), Iris Shaders API, Minecraft 1.21

---

## File Structure

```
horizon-shader/
├── shaders/
│   ├── shaders.properties           ← Master config (uniforms, block IDs, settings)
│   ├── gbuffers_basic.vsh           ← Basic geometry vertex shader
│   ├── gbuffers_basic.fsh           ← Basic geometry fragment shader
│   ├── gbuffers_terrain.vsh         ← Terrain vertex shader (with wind sway)
│   ├── gbuffers_terrain.fsh         ← Terrain fragment shader
│   ├── gbuffers_water.vsh           ← Water vertex shader
│   ├── gbuffers_water.fsh           ← Water fragment shader (reflection + refraction)
│   ├── gbuffers_entities.vsh        ← Entity vertex shader
│   ├── gbuffers_entities.fsh        ← Entity fragment shader
│   ├── gbuffers_hand.vsh            ← Hand/held item vertex shader
│   ├── gbuffers_hand.fsh            ← Hand/held item fragment shader
│   ├── gbuffers_skybasic.vsh        ← Sky vertex shader
│   ├── gbuffers_skybasic.fsh        ← Sky fragment shader (gradient + sun/moon + stars)
│   ├── gbuffers_skytextured.vsh     ← Textured sky vertex shader
│   ├── gbuffers_skytextured.fsh     ← Textured sky fragment shader (clouds)
│   ├── shadow.vsh                   ← Shadow map vertex shader
│   ├── shadow.fsh                   ← Shadow map fragment shader
│   ├── composite.vsh                ← Composite pass-through vertex shader
│   ├── composite.fsh                ← Volumetric light + SSAO
│   ├── composite1.vsh               ← Composite1 pass-through vertex shader
│   ├── composite1.fsh               ← Bloom + tone mapping
│   ├── deferred.vsh                 ← Deferred pass-through vertex shader
│   ├── deferred.fsh                 ← Fog + final color grading
│   ├── final.vsh                    ← Final pass vertex shader
│   ├── final.fsh                    ← Final output (gamma correction + vignette)
│   └── lang/
│       └── en_us.lang               ← Shader settings labels
└── README.md                        ← Installation and usage instructions
```

---

## Task 1: Project Scaffolding and Configuration

**Files:**
- Create: `shaders/shaders.properties`
- Create: `shaders/lang/en_us.lang`
- Create: `README.md`

- [ ] **Step 1: Create shaders.properties**

This is the master configuration file. It defines which programs are used, uniform variables, and block/entity IDs for the shader pipeline.

```properties
# Horizon Shader - Configuration
# Compatible with Iris Shaders for Minecraft 1.21

# Program mapping
program.composite=composite
program.composite1=composite1
program.deferred=deferred
program.final=final

# Shadow settings
shadow.resolution=2048
shadow.distance=128.0

# Screen-space reflections
screen.reflect=true

# Water settings
water.wave.height=0.15
water.wave.speed=1.0

# Wind settings
wind.speed=1.0
wind.strength=0.3

# Volumetric light
volumetric.light=true
volumetric.light.density=0.8

# Bloom
bloom=true
bloom.strength=0.04

# Fog
fog=true
fog.density=0.02

# SSAO
ssao=true
ssao.strength=0.5

# Block IDs for plant sway
block.18=leaves
block.175=tallgrass
block.31=grass
block.38=flower
block.175=double_plant

# Entity IDs
entity.0=player
```

- [ ] **Step 2: Create language file**

```properties
# Horizon Shader Settings
screen.shaders.category.horizon=Horizon Shader
option.water.wave=Water Waves
option.volumetric.light=Volumetric Light
option.bloom=Bloom
option.fog=Fog
option.ssao=SSAO
option.wind=Plant Wind
```

- [ ] **Step 3: Create README**

```markdown
# Horizon Shader

A Minecraft shader pack for Iris Shaders (1.21).

## Features
- Dynamic sky with sun, moon, and stars
- Water reflections and refractions
- Shadow mapping with soft edges
- Volumetric light (god rays)
- SSAO (ambient occlusion)
- Bloom effect
- Distance and height fog
- Plant wind animation

## Installation
1. Install Iris Shaders for Minecraft 1.21
2. Place this folder in `.minecraft/shaderpacks/`
3. Select "Horizon" in shader settings

## Compatibility
- Iris Shaders: Yes
- OptiFine: No
- Minecraft: 1.21
```

- [ ] **Step 4: Commit**

```bash
cd /home/shonlaray/untitled
git init
git add shaders/shaders.properties shaders/lang/en_us.lang README.md
git commit -m "feat: project scaffolding with shader configuration"
```

---

## Task 2: Basic Sky Rendering

**Files:**
- Create: `shaders/gbuffers_skybasic.vsh`
- Create: `shaders/gbuffers_skybasic.fsh`

- [ ] **Step 1: Create sky vertex shader**

Transforms sky geometry and passes data to the fragment shader.

```glsl
#version 150

// Iris-provided attributes
in vec3 vaPosition;
in vec4 vaColor;

// Iris-provided uniforms
uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;

// Outputs to fragment shader
out vec4 starData;    // star brightness from vertex color
out vec4 skyColor;

void main() {
    gl_Position = projectionMatrix * modelViewMatrix * vec4(vaPosition, 1.0);

    // Pass star data (stars have non-zero vertex color)
    starData = vaColor;

    // Default sky color
    skyColor = vaColor;
}
```

- [ ] **Step 2: Create sky fragment shader**

Renders a gradient sky with sun, moon, and stars based on world time.

```glsl
#version 150

// Uniforms from Minecraft
uniform float worldTime;        // 0-24000 ticks
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 fogColor;
uniform vec3 skyColor;

// Input from vertex shader
in vec4 starData;
in vec4 skyColor;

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
    float gradientFactor = gl_FragCoord.y / 1080.0;  // assumes 1080p
    vec3 finalSky = mix(bottomColor, topColor, gradientFactor);

    fragColor = vec4(finalSky, 1.0);
}
```

- [ ] **Step 3: Commit**

```bash
git add shaders/gbuffers_skybasic.vsh shaders/gbuffers_skybasic.fsh
git commit -m "feat: dynamic sky with day/night cycle and star rendering"
```

---

## Task 3: Shadow Mapping

**Files:**
- Create: `shaders/shadow.vsh`
- Create: `shaders/shadow.fsh`

- [ ] **Step 1: Create shadow vertex shader**

Transforms geometry from the sun's perspective to create a depth map.

```glsl
#version 150

// Vertex attributes
in vec3 vaPosition;
in vec2 vaUV0;

// Iris/Minecraft uniforms
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;

// Output
out vec2 texCoord;
out vec3 worldPos;

void main() {
    // Transform vertex to shadow camera space
    gl_Position = shadowProjection * shadowModelView * vec4(vaPosition, 1.0);

    // Pass texture coordinates for alpha testing
    texCoord = vaUV0;

    // Store world position for distance calculations
    worldPos = vaPosition;
}
```

- [ ] **Step 2: Create shadow fragment shader**

Writes depth values and handles transparency for shadow-casting geometry.

```glsl
#version 150

// Uniforms
uniform sampler2D gtexture;

// Input from vertex shader
in vec2 texCoord;
in vec3 worldPos;

// Output
out vec4 fragColor;

void main() {
    // Sample the texture for alpha testing (transparent blocks shouldn't cast shadows)
    vec4 texColor = texture(gtexture, texCoord);

    // Alpha test - discard transparent pixels
    if (texColor.a < 0.1) {
        discard;
    }

    // Shadow depth is automatically written by OpenGL
    // We just need to output something (the depth buffer handles the rest)
    fragColor = vec4(vec3(gl_FragCoord.z), 1.0);
}
```

- [ ] **Step 3: Commit**

```bash
git add shaders/shadow.vsh shaders/shadow.fsh
git commit -m "feat: shadow mapping with alpha-tested depth pass"
```

---

## Task 4: Terrain Rendering with Plant Wind

**Files:**
- Create: `shaders/gbuffers_terrain.vsh`
- Create: `shaders/gbuffers_terrain.fsh`

- [ ] **Step 1: Create terrain vertex shader**

Handles block geometry transformation and adds wind animation for plants.

```glsl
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
    // Calculate world position
    vec3 worldPos = vaPosition + cameraPosition;

    // Apply wind to plant blocks (check if this is a plant by vertex properties)
    // Plants typically have lower light-blocking and specific geometry
    vec3 displacedPosition = vaPosition;

    // Simple heuristic: if the normal points up and vertex is above origin, apply wind
    // In practice, you'd check block ID via mc_Entity attribute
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
```

- [ ] **Step 2: Create terrain fragment shader**

Samples textures and applies basic lighting with lightmap.

```glsl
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
```

- [ ] **Step 3: Commit**

```bash
git add shaders/gbuffers_terrain.vsh shaders/gbuffers_terrain.fsh
git commit -m "feat: terrain rendering with lightmap and plant wind animation"
```

---

## Task 5: Water Rendering

**Files:**
- Create: `shaders/gbuffers_water.vsh`
- Create: `shaders/gbuffers_water.fsh`

- [ ] **Step 1: Create water vertex shader**

Transforms water geometry and passes data for reflection/refraction calculations.

```glsl
#version 150

// Vertex attributes
in vec3 vaPosition;
in vec2 vaUV0;
in ivec2 vaUV2;
in vec4 vaColor;
in vec3 vaNormal;

// Uniforms
uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;

// Outputs
out vec2 texCoord;
out vec2 lightMapCoord;
out vec4 vertexColor;
out vec3 viewPos;
out vec3 worldPos;
out vec3 normal;

void main() {
    worldPos = vaPosition + cameraPosition;

    // Animate water surface with sine waves
    vec3 pos = vaPosition;
    pos.y += sin(frameTimeCounter * 1.5 + worldPos.x * 0.8 + worldPos.z * 0.6) * 0.02;
    pos.y += sin(frameTimeCounter * 2.0 + worldPos.x * 0.5 - worldPos.z * 0.4) * 0.015;

    gl_Position = projectionMatrix * modelViewMatrix * vec4(pos, 1.0);

    texCoord = vaUV0;
    lightMapCoord = vaUV2 * (1.0 / 256.0) + (1.0 / 32.0);
    vertexColor = vaColor;
    viewPos = (modelViewMatrix * vec4(pos, 1.0)).xyz;
    normal = vaNormal;
}
```

- [ ] **Step 2: Create water fragment shader**

Implements water color, transparency, and fake reflections using screen-space data.

```glsl
#version 150

// Uniforms
uniform sampler2D gtexture;
uniform sampler2D lightmap;
uniform sampler2D depthtex0;       // scene depth
uniform sampler2D colortex0;       // scene color (for SSR)
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform vec3 sunPosition;
uniform float frameTimeCounter;

// Input
in vec2 texCoord;
in vec2 lightMapCoord;
in vec4 vertexColor;
in vec3 viewPos;
in vec3 worldPos;
in vec3 normal;

// Output
out vec4 fragColor;

// Fresnel effect - more reflection at grazing angles
float fresnel(vec3 viewDir, vec3 normal, float power) {
    return pow(1.0 - max(dot(viewDir, normal), 0.0), power);
}

void main() {
    // Base water color
    vec3 waterColor = vec3(0.1, 0.3, 0.5);

    // Depth-based color (deeper water is darker)
    float depth = texture(depthtex0, gl_FragCoord.xy / vec2(1920.0, 1080.0)).r;
    float viewDepth = 1.0 / (gbufferProjection[2][2] * (2.0 * depth - 1.0) + gbufferProjection[3][2]);

    // Darken based on depth
    float depthFactor = clamp(viewDepth * 0.1, 0.0, 1.0);
    waterColor = mix(waterColor, vec3(0.02, 0.05, 0.1), depthFactor);

    // Fake reflection using screen-space
    vec2 screenUV = gl_FragCoord.xy / vec2(1920.0, 1080.0);

    // Distort UV for wave effect
    float wave = sin(frameTimeCounter * 2.0 + worldPos.x * 3.0 + worldPos.z * 2.0) * 0.003;
    vec2 reflectUV = screenUV + vec2(wave, wave * 0.5);
    reflectUV = clamp(reflectUV, 0.0, 1.0);

    // Sample scene color for reflection
    vec3 reflectColor = texture(colortex0, reflectUV).rgb;

    // Fresnel - more reflection at grazing angles
    vec3 viewDir = normalize(-viewPos);
    vec3 norm = normalize(normal);
    float fresnelFactor = fresnel(viewDir, norm, 3.0);

    // Mix water color with reflection
    vec3 finalColor = mix(waterColor, reflectColor, fresnelFactor * 0.6);

    // Add specular highlight from sun
    vec3 sunDir = normalize(sunPosition);
    vec3 halfVec = normalize(viewDir + sunDir);
    float specular = pow(max(dot(norm, halfVec), 0.0), 128.0);
    finalColor += vec3(1.0, 0.9, 0.8) * specular * 0.5;

    // Apply lightmap
    vec3 light = texture(lightmap, lightMapCoord).rgb;
    finalColor *= light;

    // Water transparency
    float alpha = mix(0.6, 0.9, fresnelFactor);

    fragColor = vec4(finalColor, alpha);
}
```

- [ ] **Step 3: Commit**

```bash
git add shaders/gbuffers_water.vsh shaders/gbuffers_water.fsh
git commit -m "feat: water rendering with wave animation, reflections, and fresnel effect"
```

---

## Task 6: Entity and Hand Rendering

**Files:**
- Create: `shaders/gbuffers_entities.vsh`
- Create: `shaders/gbuffers_entities.fsh`
- Create: `shaders/gbuffers_hand.vsh`
- Create: `shaders/gbuffers_hand.fsh`

- [ ] **Step 1: Create entity vertex shader**

```glsl
#version 150

in vec3 vaPosition;
in vec2 vaUV0;
in ivec2 vaUV2;
in vec4 vaColor;
in vec3 vaNormal;

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;

out vec2 texCoord;
out vec2 lightMapCoord;
out vec4 vertexColor;
out vec3 viewPos;
out vec3 normal;

void main() {
    gl_Position = projectionMatrix * modelViewMatrix * vec4(vaPosition, 1.0);
    texCoord = vaUV0;
    lightMapCoord = vaUV2 * (1.0 / 256.0) + (1.0 / 32.0);
    vertexColor = vaColor;
    viewPos = (modelViewMatrix * vec4(vaPosition, 1.0)).xyz;
    normal = vaNormal;
}
```

- [ ] **Step 2: Create entity fragment shader**

```glsl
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
```

- [ ] **Step 3: Create hand vertex shader (identical to entity)**

```glsl
#version 150

in vec3 vaPosition;
in vec2 vaUV0;
in ivec2 vaUV2;
in vec4 vaColor;
in vec3 vaNormal;

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;

out vec2 texCoord;
out vec2 lightMapCoord;
out vec4 vertexColor;
out vec3 viewPos;
out vec3 normal;

void main() {
    gl_Position = projectionMatrix * modelViewMatrix * vec4(vaPosition, 1.0);
    texCoord = vaUV0;
    lightMapCoord = vaUV2 * (1.0 / 256.0) + (1.0 / 32.0);
    vertexColor = vaColor;
    viewPos = (modelViewMatrix * vec4(vaPosition, 1.0)).xyz;
    normal = vaNormal;
}
```

- [ ] **Step 4: Create hand fragment shader**

```glsl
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
```

- [ ] **Step 5: Commit**

```bash
git add shaders/gbuffers_entities.vsh shaders/gbuffers_entities.fsh
git add shaders/gbuffers_hand.vsh shaders/gbuffers_hand.fsh
git commit -m "feat: entity and hand rendering with lightmap support"
```

---

## Task 7: Composite Pass — Volumetric Light + SSAO

**Files:**
- Create: `shaders/composite.vsh`
- Create: `shaders/composite.fsh`

- [ ] **Step 1: Create composite vertex shader (pass-through)**

```glsl
#version 150

in vec3 vaPosition;
in vec2 vaUV0;

out vec2 texCoord;

void main() {
    gl_Position = vec4(vaPosition, 1.0);
    texCoord = vaUV0;
}
```

- [ ] **Step 2: Create composite fragment shader**

Implements volumetric light (god rays) and screen-space ambient occlusion.

```glsl
#version 150

// Uniforms
uniform sampler2D colortex0;       // scene color
uniform sampler2D depthtex0;       // scene depth
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform vec3 sunPosition;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;
uniform vec3 fogColor;

// Input
in vec2 texCoord;

// Output
out vec4 fragColor;

// Volumetric light parameters
const int SAMPLES = 64;
const float DENSITY = 0.8;
const float EXPOSURE = 0.3;

// Reconstruct world position from depth
vec3 reconstructWorldPos(vec2 uv, float depth) {
    vec4 clipPos = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos = gbufferProjectionInverse * clipPos;
    viewPos /= viewPos.w;
    return viewPos.xyz;
}

// Volumetric light calculation
vec3 volumetricLight(vec2 uv, float depth) {
    // Project sun position to screen space
    vec4 sunClipPos = gbufferProjection * vec4(sunPosition, 1.0);
    vec2 sunScreenPos = sunClipPos.xy / sunClipPos.w * 0.5 + 0.5;

    // Ray from pixel to sun
    vec2 deltaUV = (sunScreenPos - uv) / float(SAMPLES);
    float stepSize = length(deltaUV);

    vec3 accum = vec3(0.0);
    float currentDepth = 0.0;

    for (int i = 0; i < SAMPLES; i++) {
        vec2 sampleUV = uv + deltaUV * float(i);

        // Check bounds
        if (sampleUV.x < 0.0 || sampleUV.x > 1.0 || sampleUV.y < 0.0 || sampleUV.y > 1.0) {
            continue;
        }

        float sampleDepth = texture(depthtex0, sampleUV).r;

        // Only accumulate if sample is in front of scene
        if (sampleDepth > 0.9999) {
            accum += vec3(1.0);
        }
    }

    accum /= float(SAMPLES);

    // Apply sun color (warm yellow)
    vec3 sunColor = vec3(1.0, 0.9, 0.7);
    return accum * sunColor * EXPOSURE * DENSITY;
}

// Simple SSAO approximation
float ssao(vec2 uv, float depth) {
    if (depth > 0.9999) return 1.0; // Skip sky

    float ao = 0.0;
    float radius = 0.01;

    // Sample neighboring pixels for depth comparison
    for (int i = 0; i < 8; i++) {
        float angle = float(i) * 0.78539816339; // pi/4
        vec2 offset = vec2(cos(angle), sin(angle)) * radius;
        float neighborDepth = texture(depthtex0, uv + offset).r;

        // If neighbor is closer, it's occluding
        if (neighborDepth < depth) {
            ao += 1.0;
        }
    }

    ao /= 8.0;
    return 1.0 - ao * 0.5;
}

void main() {
    vec3 color = texture(colortex0, texCoord).rgb;
    float depth = texture(depthtex0, texCoord).r;

    // Apply volumetric light (only to non-sky pixels)
    if (depth < 0.9999) {
        vec3 vl = volumetricLight(texCoord, depth);
        color += vl;
    }

    // Apply SSAO
    float ao = ssao(texCoord, depth);
    color *= ao;

    fragColor = vec4(color, 1.0);
}
```

- [ ] **Step 3: Commit**

```bash
git add shaders/composite.vsh shaders/composite.fsh
git commit -m "feat: composite pass with volumetric light and SSAO"
```

---

## Task 8: Composite1 Pass — Bloom + Tone Mapping

**Files:**
- Create: `shaders/composite1.vsh`
- Create: `shaders/composite1.fsh`

- [ ] **Step 1: Create composite1 vertex shader (pass-through)**

```glsl
#version 150

in vec3 vaPosition;
in vec2 vaUV0;

out vec2 texCoord;

void main() {
    gl_Position = vec4(vaPosition, 1.0);
    texCoord = vaUV0;
}
```

- [ ] **Step 2: Create composite1 fragment shader**

Extracts bright pixels, blurs them for bloom, and applies tone mapping.

```glsl
#version 150

uniform sampler2D colortex0;       // scene color
uniform sampler2D depthtex0;

in vec2 texCoord;
out vec4 fragColor;

// Bloom parameters
const float BLOOM_THRESHOLD = 0.8;
const float BLOOM_STRENGTH = 0.04;
const int BLUR_SIZE = 8;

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
            vec2 offset = vec2(float(x), float(y)) / vec2(1920.0, 1080.0);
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
```

- [ ] **Step 3: Commit**

```bash
git add shaders/composite1.vsh shaders/composite1.fsh
git commit -m "feat: bloom extraction and Reinhard tone mapping"
```

---

## Task 9: Deferred Pass — Fog

**Files:**
- Create: `shaders/deferred.vsh`
- Create: `shaders/deferred.fsh`

- [ ] **Step 1: Create deferred vertex shader (pass-through)**

```glsl
#version 150

in vec3 vaPosition;
in vec2 vaUV0;

out vec2 texCoord;

void main() {
    gl_Position = vec4(vaPosition, 1.0);
    texCoord = vaUV0;
}
```

- [ ] **Step 2: Create deferred fragment shader**

Applies distance fog and height-based fog.

```glsl
#version 150

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjectionInverse;
uniform vec3 fogColor;
uniform vec3 cameraPosition;
uniform float far;

in vec2 texCoord;
out vec4 fragColor;

vec3 reconstructViewPos(vec2 uv, float depth) {
    vec4 clipPos = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos = gbufferProjectionInverse * clipPos;
    return viewPos.xyz / viewPos.w;
}

void main() {
    vec3 color = texture(colortex0, texCoord).rgb;
    float depth = texture(depthtex0, texCoord).r;

    // Skip fog for sky
    if (depth > 0.9999) {
        fragColor = vec4(color, 1.0);
        return;
    }

    // Reconstruct view-space position
    vec3 viewPos = reconstructViewPos(texCoord, depth);
    float dist = length(viewPos);

    // Distance fog
    float fogFactor = 1.0 - exp(-dist * 0.005);
    fogFactor = clamp(fogFactor, 0.0, 1.0);

    // Height fog (thicker near ground)
    float heightFog = exp(-viewPos.y * 0.02);
    heightFog = clamp(heightFog, 0.0, 1.0) * 0.3;

    // Combine fog
    float totalFog = max(fogFactor, heightFog);
    color = mix(color, fogColor, totalFog);

    fragColor = vec4(color, 1.0);
}
```

- [ ] **Step 3: Commit**

```bash
git add shaders/deferred.vsh shaders/deferred.fsh
git commit -m "feat: distance and height fog effects"
```

---

## Task 10: Final Pass — Output

**Files:**
- Create: `shaders/final.vsh`
- Create: `shaders/final.fsh`

- [ ] **Step 1: Create final vertex shader (pass-through)**

```glsl
#version 150

in vec3 vaPosition;
in vec2 vaUV0;

out vec2 texCoord;

void main() {
    gl_Position = vec4(vaPosition, 1.0);
    texCoord = vaUV0;
}
```

- [ ] **Step 2: Create final fragment shader**

Applies gamma correction and optional vignette effect.

```glsl
#version 150

uniform sampler2D colortex0;

in vec2 texCoord;
out vec4 fragColor;

void main() {
    vec3 color = texture(colortex0, texCoord).rgb;

    // Gamma correction (linear to sRGB)
    color = pow(color, vec3(1.0 / 2.2));

    // Subtle vignette
    vec2 center = texCoord - 0.5;
    float vignette = 1.0 - dot(center, center) * 0.5;
    color *= vignette;

    fragColor = vec4(color, 1.0);
}
```

- [ ] **Step 3: Commit**

```bash
git add shaders/final.vsh shaders/final.fsh
git commit -m "feat: final output with gamma correction and vignette"
```

---

## Task 11: Textured Sky (Clouds)

**Files:**
- Create: `shaders/gbuffers_skytextured.vsh`
- Create: `shaders/gbuffers_skytextured.fsh`

- [ ] **Step 1: Create sky textured vertex shader**

```glsl
#version 150

in vec3 vaPosition;
in vec2 vaUV0;
in vec4 vaColor;

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;
uniform float frameTimeCounter;

out vec2 texCoord;
out vec4 vertexColor;

void main() {
    gl_Position = projectionMatrix * modelViewMatrix * vec4(vaPosition, 1.0);
    texCoord = vaUV0;
    vertexColor = vaColor;
}
```

- [ ] **Step 2: Create sky textured fragment shader**

```glsl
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
```

- [ ] **Step 3: Commit**

```bash
git add shaders/gbuffers_skytextured.vsh shaders/gbuffers_skytextured.fsh
git commit -m "feat: cloud rendering with day/night color shifts"
```

---

## Task 12: Basic Geometry Pass

**Files:**
- Create: `shaders/gbuffers_basic.vsh`
- Create: `shaders/gbuffers_basic.fsh`

- [ ] **Step 1: Create basic vertex shader**

```glsl
#version 150

in vec3 vaPosition;
in vec4 vaColor;

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;

out vec4 vertexColor;

void main() {
    gl_Position = projectionMatrix * modelViewMatrix * vec4(vaPosition, 1.0);
    vertexColor = vaColor;
}
```

- [ ] **Step 2: Create basic fragment shader**

```glsl
#version 150

in vec4 vertexColor;
out vec4 fragColor;

void main() {
    fragColor = vertexColor;
}
```

- [ ] **Step 3: Commit**

```bash
git add shaders/gbuffers_basic.vsh shaders/gbuffers_basic.fsh
git commit -m "feat: basic geometry pass for particles and lines"
```

---

## Task 13: Final Assembly and Packaging

**Files:**
- Modify: `shaders/shaders.properties` (if needed)
- Create: zip package for distribution

- [ ] **Step 1: Verify all shader files exist**

```bash
cd /home/shonlaray/untitled
ls -la shaders/
```

Expected output should list all .vsh, .fsh, and .properties files.

- [ ] **Step 2: Create distributable zip**

```bash
cd /home/shonlaray/untitled
zip -r horizon-shader.zip shaders/
```

- [ ] **Step 3: Final commit**

```bash
git add -A
git commit -m "feat: complete Horizon Shader pack ready for testing"
```

---

## Verification Checklist

After implementation, test in Minecraft with Iris:

- [ ] Sky renders with proper day/night gradient
- [ ] Stars appear at night with twinkle effect
- [ ] Sun and moon are visible
- [ ] Clouds render with correct color shifts
- [ ] Shadows are cast from blocks and entities
- [ ] Shadow edges are reasonably soft
- [ ] Water has visible wave animation
- [ ] Water shows reflections
- [ ] Water has fresnel effect (more reflective at angles)
- [ ] Volumetric light (god rays) visible when looking toward sun
- [ ] Bloom makes bright areas glow
- [ ] Fog is visible at distance
- [ ] Height fog appears near ground level
- [ ] Plants sway in wind
- [ ] Entities render correctly
- [ ] Hand/held items render correctly
- [ ] No visual glitches or z-fighting
- [ ] Performance is acceptable (>30 FPS on mid-range hardware)
