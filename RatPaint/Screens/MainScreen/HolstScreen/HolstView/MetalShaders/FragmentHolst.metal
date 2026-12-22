#include <metal_stdlib>
#include "VertexOut.h"
using namespace metal;

fragment float4 fragmentHolst(VertexOut in [[stage_in]], texture2d<float> tex [[texture(0)]]) {
    constexpr sampler s(address::clamp_to_zero, filter::nearest);
    return tex.sample(s, in.texCoords);
}
