import simd

struct Uniforms {
    let transformMatrix: matrix_float3x3
    let textureSize: SIMD2<Float>
    let screenSize: SIMD2<Float>
}
