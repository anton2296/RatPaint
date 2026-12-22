#include "Brushstokes.h"
#include "Layer.h"

#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 uv;
    float opacity;
};

// Структура на входе (должна строго соответствовать BrushVertex в Swift)
struct VertexIn {
    float2 position [[attribute(0)]];
    float2 uv       [[attribute(1)]];
    float  opacity  [[attribute(2)]];
};

fragment float4 stampFragment(VertexOut in [[stage_in]]) {
    // Вычисляем расстояние от центра отпечатка (0,0)
    float distance = length(in.uv);
    
    // Формируем жесткий круг с мягким краем в 1 пиксель для сглаживания (Anti-aliasing)
    float edgeSoftness = fwidth(distance);
    float alpha = 1.0 - smoothstep(1.0 - edgeSoftness, 1.0, distance);
    
    // Применяем переменную прозрачность кисти
    float finalAlpha = alpha * in.opacity;
    
    // Если вылетели за радиус круга - отсекаем
    if (finalAlpha <= 0.0) { discard_fragment(); }
    
    return float4(0.0, 0.0, 0.0, finalAlpha); // Черный цвет с нашей альфой
}

vertex VertexOut brush_vertex_main(VertexIn in [[stage_in]]) {
    VertexOut out;
    
    // Умножаем 2D позицию на матрицу проекции, чтобы перевести пиксели в Clip Space (-1...1)
    out.position = float4(in.position, 0.0, 1.0);
    
    // Пробрасываем текстурные координаты (интерполируются между вершинами треугольника)
    out.uv = in.uv;
    
    // Пробрасываем значение прозрачности для этого конкретного отпечатка
    out.opacity = in.opacity;
    
    return out;
}
