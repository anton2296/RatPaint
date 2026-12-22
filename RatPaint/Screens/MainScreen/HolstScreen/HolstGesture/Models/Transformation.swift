import simd
import Foundation
import CoreGraphics

struct Transformation: Equatable {
    let transformMatrix: matrix_float3x3
    let viewSize: CGSize

    init(transformMatrix: matrix_float3x3 = .identity,
         viewSize: CGSize = .zero) {
        self.transformMatrix = transformMatrix
        self.viewSize = viewSize
    }

    init(
        previosTransform: Transformation? = nil,
        center: CGPoint,
        angle: RatAngle,
        zoom: Float,
        offset: CGPoint,
        viewSize: CGSize
    ) {
        let previosMatrix: matrix_float3x3
        self.viewSize = viewSize
        if let previosTransform = previosTransform {
            if previosTransform.viewSize != viewSize {
                self.transformMatrix = previosTransform.transformMatrix
                return
            }
            previosMatrix = previosTransform.transformMatrix
        } else {
            previosMatrix = .identity
        }

        let viewSize = SIMD2<Float>(Float(viewSize.width), Float(viewSize.height))
        let offset = SIMD2<Float>(Float(offset.x), Float(-offset.y)) * viewSize
        let center = SIMD2<Float>(Float(center.x - 0.5), Float(-center.y + 0.5)) * viewSize
        let scale = zoom
        let rotation = angle.rad

        let toOriginMatrix = simd_float3x3.translation(x: -center.x, y: -center.y)
        let scaleMatrix = simd_float3x3.scaling(x: scale, y: scale)
        let rotateMatrix = simd_float3x3.rotation(radians: rotation)
        let translateMatrix = simd_float3x3.translation(x: offset.x, y: offset.y)
        let fromOriginMatrix = simd_float3x3.translation(x: center.x, y: center.y)
        
        self.transformMatrix = translateMatrix * fromOriginMatrix * rotateMatrix * scaleMatrix * toOriginMatrix * previosMatrix
    }
}
