#include "PixelBlendFuncs.h"

float4 blendColors(float4 bottomColor, float4 topColor) {
    // Вычисление результирующей альфы
    float finalAlpha = topColor.a + bottomColor.a * (1.0 - topColor.a);
    
    // Смешивание RGB каналов (Straight Alpha)
    float3 finalRgb = topColor.rgb * topColor.a + bottomColor.rgb * bottomColor.a * (1.0 - topColor.a);
    
    // Нормализация RGB, если итоговая альфа не нулевая
    if (finalAlpha > 0.0) {
        finalRgb /= finalAlpha;
    }

    return float4(finalRgb, finalAlpha);
}

float3 normalBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha) {
    return appliedRGB * appliedAlpha + baseRGB * (1.0f - appliedAlpha);
}

float3 multiplyBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha) {
    return baseRGB * appliedRGB * appliedAlpha + baseRGB * (1.0f - appliedAlpha);
}

float3 screenBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha) {
    return 1.0f - (1.0f - baseRGB) * (1.0f - appliedRGB); // TODO: Add interaction with appliedAlpha
}

float3 overlayBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha) {
    return select(
        2.0f * baseRGB * appliedRGB,
        1.0f - 2.0f * (1.0f - baseRGB) * (1.0f - appliedRGB),
        baseRGB < 0.5f
    );  // TODO: Add interaction with appliedAlpha
}

float3 darkenBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha) {
    return min(baseRGB, appliedRGB * appliedAlpha);
}

float3 lightenBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha) {
    return max(baseRGB, appliedRGB * appliedAlpha);
}

float3 colorBurnBlend(float3 baseRGB, float3 blendRGB, float baseAlpha, float blendAlpha) {
    return select(
        1.0f - (1.0f - baseRGB) / blendRGB,
        0.0f,
        blendRGB > 0.0f
    );  // TODO: Add interaction with appliedAlpha
}

float3 colorDodgeBlend(float3 baseRGB, float3 blendRGB, float baseAlpha, float blendAlpha) {
    return select(
        baseRGB / (1.0f - blendRGB),
        1.0f,
        blendRGB < 1.0f
    ); // TODO: Add interaction with appliedAlpha
}

float3 linearBurnBlend(float3 baseRGB, float3 blendRGB, float baseAlpha, float blendAlpha) {
    return max(baseRGB + blendRGB - 1.0f, 0.0f);
}

float3 linearDodgeBlend(float3 baseRGB, float3 blendRGB, float baseAlpha, float blendAlpha) {
    return baseRGB + blendRGB;
}
