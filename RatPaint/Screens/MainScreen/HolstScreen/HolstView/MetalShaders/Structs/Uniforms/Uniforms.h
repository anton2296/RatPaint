#ifndef Uniforms_h
#define Uniforms_h
using namespace metal;

struct Uniforms {
    float3x3 transformMatrix;
    float2   textureSize;
    float2   screenSize;
};

#endif /* Uniforms_h */
