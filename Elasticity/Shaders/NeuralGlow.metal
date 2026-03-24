/*
 NeuralGlow.metal
 Elasticity

 Full Metal vertex + fragment shader pair for the neural pathway cylinders.
 Attached to pathway nodes via SCNProgram for maximum control over the glow.

 Design intent:
   - Self-illuminated (constant lighting model — no diffuse, no specular)
   - Animated rim bloom that pulses at different rates per node via a phase offset
   - Alpha falls off smoothly toward the cylinder caps (fade at ends)
   - Works with SceneKit's SCNSceneBuffer (built-in per-frame uniforms)
*/

#include <metal_stdlib>
#include <SceneKit/scn_metal>
using namespace metal;

// MARK: - SceneKit built-in structs

struct SCNSceneBuffer {
    float4x4 viewTransform;
    float4x4 inverseViewTransform;
    float4x4 projectionTransform;
    float4x4 viewProjectionTransform;
    float4x4 viewToCubeTransform;
    float4    ambientLightingColor;
    float4    fogColor;
    float3    fogParameters;        // x=start, y=end, z=density
    float2    inverseResolution;
    float     time;                 // elapsed seconds — key for animation
    float     environmentIntensity;
};

struct NodeBuffer {
    float4x4 modelTransform;
    float4x4 inverseModelTransform;
    float4x4 modelViewTransform;
    float4x4 inverseModelViewTransform;
    float4x4 normalTransform;
    float4x4 modelViewProjectionTransform;
    float2x3 boundingBox;
};

// MARK: - Vertex stage

struct VertexIn {
    float3 position  [[attribute(SCNVertexSemanticPosition)]];
    float3 normal    [[attribute(SCNVertexSemanticNormal)]];
    float2 texcoord  [[attribute(SCNVertexSemanticTexcoord0)]];
};

struct VertexOut {
    float4 position [[position]];
    float3 worldNormal;
    float3 worldPosition;
    float2 texcoord;
    float  viewDepth;   // 0 = near, 1 = far cap of cylinder (for fade)
};

vertex VertexOut neuralGlowVertex(VertexIn        in       [[stage_in]],
                                   constant SCNSceneBuffer& frame    [[buffer(0)]],
                                   constant NodeBuffer&      node     [[buffer(1)]]) {
    VertexOut out;

    float4 worldPos4 = node.modelTransform * float4(in.position, 1.0);
    out.worldPosition = worldPos4.xyz;
    out.position      = node.modelViewProjectionTransform * float4(in.position, 1.0);

    // Normal in world space (for rim calculation)
    out.worldNormal   = normalize((node.normalTransform * float4(in.normal, 0.0)).xyz);

    out.texcoord   = in.texcoord;
    // Use V coordinate of texcoord as position along the cylinder length (0=top, 1=bottom)
    out.viewDepth  = in.texcoord.y;

    return out;
}

// MARK: - Fragment stage

fragment float4 neuralGlowFragment(VertexOut                 in       [[stage_in]],
                                    constant SCNSceneBuffer& frame    [[buffer(0)]],
                                    constant NodeBuffer&      node     [[buffer(1)]]) {
    float time = frame.time;

    // ── Pulse ────────────────────────────────────────────────────────────
    // Each cylinder gets a unique phase from its world position to desync pulses
    float phase  = dot(in.worldPosition, float3(1.7, 3.1, 2.3)) * 0.5;
    float pulse  = 0.5 + 0.5 * sin(time * 2.8 + phase);

    // Slower secondary wave for organic feel
    float pulse2 = 0.5 + 0.5 * sin(time * 1.1 + phase * 1.7 + 1.3);

    float combinedPulse = mix(pulse, pulse2, 0.35);

    // ── Rim / Fresnel ────────────────────────────────────────────────────
    // Brighten where the surface faces away from the camera (silhouette edges)
    float3 viewDir = normalize(-in.worldPosition);  // approximate in world space
    float  nDotV   = abs(dot(normalize(in.worldNormal), viewDir));
    float  rim     = pow(1.0 - nDotV, 1.8);

    // ── Cap fade ─────────────────────────────────────────────────────────
    // Fade alpha smoothly near the ends of the cylinder (avoids hard cut-offs)
    float capFade = smoothstep(0.0, 0.12, in.viewDepth) *
                    smoothstep(1.0, 0.88, in.viewDepth);

    // ── Final color ──────────────────────────────────────────────────────
    // Colour tint is set per material via the emission channel by BrainScene.
    // Here we just compute the glow shape; the tint comes from the diffuse sampler
    // which is set to the emission colour via SCNProgram.handleBindingOfSymbol.
    float glowStrength = (0.55 + 0.45 * combinedPulse) * (0.6 + 0.4 * rim);

    float alpha = glowStrength * capFade;

    return float4(float3(1.0) * glowStrength, alpha);
}
