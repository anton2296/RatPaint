#include <metal_stdlib>
#include "VertexOut.h"
#include "Uniforms.h"
using namespace metal;

vertex VertexOut vertexHolst(uint vertexID [[vertex_id]],
                             constant Uniforms& uniforms [[buffer(1)]]
                             ) {
    // 1. Базовые вершины квада (от -0.5 до 0.5 — центрированы в нуле)
    float2 positions[] = {
        float2(-0.5, -0.5), // 0: левый нижний
        float2( 0.5, -0.5), // 1: правый нижний
        float2(-0.5,  0.5), // 2: левый верхний
        float2( 0.5,  0.5)  // 3: правый верхний
    };

    float2 texCoords[] = {
        float2(0.0, 1.0), // 0: низ
        float2(1.0, 1.0), // 1: низ
        float2(0.0, 0.0), // 2: верх
        float2(1.0, 0.0)  // 3: верх
    };

    float2 localPos = positions[vertexID];
    float2 uv = texCoords[vertexID];
    float2 fitScale = float2(uniforms.textureSize.x, uniforms.textureSize.y);
    
    
    float2 pixelPos = localPos * fitScale;
    
    float3 finalPos = uniforms.transformMatrix * float3(pixelPos, 1.0);
    float2 ndcPos = finalPos.xy / (uniforms.screenSize * 0.5);
    
    VertexOut out;
    out.position = float4(ndcPos, 0.0, 1.0);
    out.texCoords = uv;
    
    return out;
}
