#include "Brushstokes.h"
#include "Layer.h"

#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float edgeOffset; // От -1.0 (левый край) до 1.0 (правый край)
};

struct LineUniforms {
    float4 color;     // Цвет из Swift (currentBrush.color)
    float density;    // Жесткость из Swift (currentBrush.density)
};

struct LineVertex {
    float2 position [[attribute(0)]];
    float edgeOffset [[attribute(1)]];
};

vertex VertexOut airbrushVertexMain(LineVertex in [[stage_in]]) {
    VertexOut out;
    out.position = float4(in.position.x, in.position.y, 0.0, 1.0);
    out.edgeOffset = in.edgeOffset; // Передаем координату во фрагментный шейдер
    return out;
}

fragment float4 airbrushFragment(VertexOut in [[stage_in]],
                                 constant LineUniforms &uniforms [[buffer(0)]]) { // Принимаем буфер 0
    // 1. Считаем спад интенсивности баллончика к краям
    float distanceFromCenter = abs(in.edgeOffset);

    float sprayIntensity = 1.0 - distanceFromCenter;
    sprayIntensity = clamp(sprayIntensity, 0.0, 1.0);

    // Применяем жесткость краев (density).
    // Чем выше density, тем быстрее краска исчезает к краям
    sprayIntensity = pow(sprayIntensity, uniforms.density);

    // 2. Считаем итоговую альфу пикселя
    // Учитываем и форму баллончика (sprayIntensity), и общую прозрачность кисти (in.opacity)
    float finalAlpha = sprayIntensity * uniforms.color.a;

    // 3. Возвращаем итоговый цвет линии
    return float4(uniforms.color.rgb, finalAlpha);
}
