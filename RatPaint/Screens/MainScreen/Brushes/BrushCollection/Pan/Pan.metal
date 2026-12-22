#include "Brushstokes.h"
#include "Layer.h"

#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
};

struct LineUniforms {
    float4 color;     // Цвет из Swift (currentBrush.color)
};

struct LineVertex {
    float2 position [[attribute(0)]];
};

vertex VertexOut panVertexMain(LineVertex in [[stage_in]]) {
    VertexOut out;
    out.position = float4(in.position.x, in.position.y, 0.0, 1.0);
    return out;
}

fragment float4 panFragment(VertexOut in [[stage_in]],
                                 constant LineUniforms &uniforms [[buffer(0)]]) { // Принимаем буфер 0
    return uniforms.color;
}
