#include "Layer.h"

float3 checkerboard(float3 baseRGB,
                    float3 appliedRGB,
                    uint checkerboardSize,
                    uint2 gid,
                    uint2 size) {
    uint2 offset = (size % checkerboardSize) / 2;
    uint xSquare = (gid.x - offset.x + checkerboardSize) / checkerboardSize;
    uint ySquare = (gid.y - offset.y + checkerboardSize) / checkerboardSize;
    bool isEvenSum = ((xSquare + ySquare) % 2 == 0);
    return isEvenSum ? baseRGB : appliedRGB;
}

kernel void blendArgumentBuffers(
    device const Layer* layers             [[buffer(0)]],
    constant uint& layerCount              [[buffer(1)]],
    // constant float4& bgColor               [[buffer(2)]],
    texture2d<float, access::write> outTex [[texture(0)]],
    uint2 gid                              [[thread_position_in_grid]])
{
    if (gid.x >= outTex.get_width() || gid.y >= outTex.get_height()) return;

    // Базовый цвет холста
    // float3 compositeRGB = float3(0.5, 0.5, 0.5);
    float3 compositeRGB = checkerboard(float3(0.52, 0.52, 0.52),
                                       float3(0.48, 0.48, 0.48),
                                       75,
                                       gid,
                                       uint2(outTex.get_width(),
                                             outTex.get_height())
                                       );
//    compositeRGB = normalBlend(compositeRGB, bgColor.rgb, bgColor.a);

    // Создаем стандартный сэмплер для выборки текстур
    // Используем clamp_to_zero, чтобы всё, что выходит за рамки слоя, было прозрачным
    constexpr sampler textureSampler(coord::normalized,
                                     address::clamp_to_zero,
                                     filter::linear);

    for (uint i = 0; i < layerCount; i++) {
        device const Layer& layer = layers[i];
        if (layer.opacity == 0.0) { continue; }
        // Если текстура не передана, пропускаем слой
        if (is_null_texture(layer.texture)) continue;

        // 1. Переводим текущую позицию пикселя холста с учетом смещения слоя
        float2 layerPixelPos = float2(gid) - layer.offset;
        
        // 2. Получаем размеры текущего слоя
        float2 layerSize = float2(layer.texture.get_width(), layer.texture.get_height());
        
        // 3. Рассчитываем нормализованные текстурные координаты (от 0.0 до 1.0) с учетом масштаба
        float2 uv = (layerPixelPos / (layerSize * layer.scale));

        // Проверяем, попадает ли текущий пиксель холста в границы слоя
        if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
            
            // Выборка цвета из текстуры слоя разного разрешения
            float4 layerColor = layer.texture.sample(textureSampler, uv);

            // Пропуск итерации, если пиксель полностью прозрачный
            if (layerColor.a < 0.0001) { continue; }

            // Применяем прозрачность слоя
            layerColor.a *= layer.opacity;
            compositeRGB = normalBlend(compositeRGB, layerColor.rgb, layerColor.a);
//            switch (layer.blendMode) {
//                case 1: compositeRGB = normalBlend(compositeRGB, layerColor.rgb, layerColor.a);
//                case 2: compositeRGB = multiplyBlend(compositeRGB, layerColor.rgb, layerColor.a);
//                case 3: compositeRGB = screenBlend(compositeRGB, layerColor.rgb, layerColor.a);
//                case 4: compositeRGB = overlayBlend(compositeRGB, layerColor.rgb, layerColor.a);
//                case 5: compositeRGB = darkenBlend(compositeRGB, layerColor.rgb, layerColor.a);
//                case 6: compositeRGB = lightenBlend(compositeRGB, layerColor.rgb, layerColor.a);
//            }
        }
    }

    // Записываем итоговый пиксель на холст
    outTex.write(float4(compositeRGB, 1.0f), gid);
}
