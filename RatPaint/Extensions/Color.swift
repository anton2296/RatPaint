import SwiftUI

extension Color {
    var rgba: SIMD4<Float> {
        guard let components = UIColor(self).cgColor.components else {
            return .zero
        }
        if components.count != 4 {
            return .zero
        }
        return SIMD4<Float>(
            Float(components[0]),
            Float(components[1]),
            Float(components[2]),
            Float(components[3])
        )
    }
}
