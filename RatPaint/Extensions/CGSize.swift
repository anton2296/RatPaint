import CoreGraphics

// MARK: - Var
extension CGSize {
    var square: CGFloat {
        return self.width * self.height
    }

    var perimeter: CGFloat {
        return (self.width + self.height) * 2
    }

    var min: CGFloat {
        return Swift.min(self.width, self.height)
    }
}

// MARK: - Static
extension CGSize {
    static func + (lhs: CGSize, rhs: CGSize) -> CGSize {
        return CGSize(width: lhs.width + rhs.width, height: lhs.height + rhs.height)
    }

    static func - (lhs: CGSize, rhs: CGSize) -> CGSize {
        return CGSize(width: lhs.width - rhs.width, height: lhs.height - rhs.height)
    }

    static func * (lhs: CGSize, rhs: CGSize) -> CGSize {
        return CGSize(width: lhs.width * rhs.width, height: lhs.height * rhs.height)
    }

    static func / (lhs: CGSize, rhs: CGSize) -> CGSize {
        return CGSize(width: lhs.width / rhs.width, height: lhs.height / rhs.height)
    }

    static func * (lhs: CGSize, rhs: CGFloat) -> CGSize {
        return CGSize(width: lhs.width * rhs, height: lhs.height * rhs)
    }

    static func / (lhs: CGSize, rhs: CGFloat) -> CGSize {
        return CGSize(width: lhs.width / rhs, height: lhs.height / rhs)
    }
}

import simd

// MARK: - SIMD2
extension CGSize {
    var simd: SIMD2<Float> {
        return SIMD2<Float>(Float(self.width), Float(self.height))
    }
}
