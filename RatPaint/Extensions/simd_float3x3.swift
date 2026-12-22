import simd
import CoreGraphics

extension simd_float3x3 {
    // 1. Матрица единичная (Identity)
    static let identity = simd_float3x3(1.0)
    
    // 2. Матрица переноса (Translation)
    static func translation(x: Float, y: Float) -> simd_float3x3 {
        return simd_float3x3(
            simd_float3(1, 0, 0),
            simd_float3(0, 1, 0),
            simd_float3(x, y, 1) // В column-major последний столбец задает смещение
        )
    }
    
    // 3. Матрица масштабирования (Scaling)
    static func scaling(x: Float, y: Float) -> simd_float3x3 {
        return simd_float3x3(
            simd_float3(x, 0, 0),
            simd_float3(0, y, 0),
            simd_float3(0, 0, 1)
        )
    }

    // 4. Матрица поворота (Rotation) — угол в радианах
    static func rotation(radians: Float) -> simd_float3x3 {
        let cos = cosf(radians)
        let sin = sinf(radians)
        return simd_float3x3(
            simd_float3(cos,  sin, 0),
            simd_float3(-sin, cos, 0),
            simd_float3(0,    0,   1)
        )
    }

    static func aspectFit(source: CGSize, target: CGSize) -> simd_float3x3 {
        let scale = Float(min(target.width / source.width, target.height / source.height))
        
        // В simd матрицы заполняются по столбцам (column-major)
        return simd_float3x3(
            simd_float3(scale, 0,     0),   // Первый столбец
            simd_float3(0,     scale, 0),   // Второй столбец
            simd_float3(0,     0,     1)    // Третий столбец (трансляция)
        )
    }

    static func inversiveAspectFit(source: CGSize, target: CGSize) -> simd_float3x3 {
        let scale = 1/Float(min(target.width / source.width, target.height / source.height))
        
        // В simd матрицы заполняются по столбцам (column-major)
        return simd_float3x3(
            simd_float3(scale, 0,     0),   // Первый столбец
            simd_float3(0,     scale, 0),   // Второй столбец
            simd_float3(0,     0,     1)    // Третий столбец (трансляция)
        )
    }
}
