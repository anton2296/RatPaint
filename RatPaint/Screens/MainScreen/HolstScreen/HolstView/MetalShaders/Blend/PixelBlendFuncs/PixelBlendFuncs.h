#ifndef PixelBlendFuncs_h
#define PixelBlendFuncs_h

#include <metal_stdlib>
using namespace metal;

float3 normalBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha);

float3 multiplyBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha);

float3 screenBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha);

float3 overlayBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha);

float3 darkenBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha);

float3 lightenBlend(float3 baseRGB, float3 appliedRGB, float appliedAlpha);

float3 colorBurnBlend(float3 baseRGB, float3 blendRGB, float baseAlpha, float blendAlpha);

float3 colorDodgeBlend(float3 baseRGB, float3 blendRGB, float baseAlpha, float blendAlpha);

float3 linearBurnBlend(float3 baseRGB, float3 blendRGB, float baseAlpha, float blendAlpha);

float3 linearDodgeBlend(float3 baseRGB, float3 blendRGB, float baseAlpha, float blendAlpha);
#endif
