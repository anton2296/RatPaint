
#ifndef Layer_h
#define Layer_h

#include "PixelBlendFuncs.h"
#include <metal_stdlib>
using namespace metal;

// Структура одного слоя внутри Argument Buffer
struct Layer {
    texture2d<float, access::sample> texture [[id(0)]];
    float opacity                            [[id(1)]];
    float2 offset                            [[id(2)]]; // Смещение (X, Y) в пикселях холста
    float2 scale                             [[id(3)]]; // Масштаб (X, Y). Дефолт: (1.0, 1.0)
    uint blendMode                           [[id(4)]];   // Тип смешивания (0 - Normal, 1 - Multiply и т.д.)
};

#endif /* Layer_h */
