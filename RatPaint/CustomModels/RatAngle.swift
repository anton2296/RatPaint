import Foundation

struct RatAngle {
    var rad: Float {
        get {
            return self._rad
        }
        set {
            self._rad = RatAngle.simplificationRad(newValue)
        }
    }

    var degrees: Float {
        get {
            return self.rad * 180 / Float.pi
        }
        set {
            self.rad = newValue * Float.pi / 180
        }
    }
    
    init(rad: Float = 0) {
        self._rad = RatAngle.simplificationRad(rad)
    }

    private var _rad: Float

    private static func simplificationRad(_ rad: Float) -> Float {
        let signRad = rad.truncatingRemainder(dividingBy: 2 * Float.pi)
        return signRad >= 0 ? signRad : 2 * Float.pi + signRad
    }
}

// MARK: - Equatable
extension RatAngle: Equatable {
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.rad == rhs.rad
    }
}

// MARK: - Math support
extension RatAngle {
    init(firstPoint: CGPoint, secondPoint: CGPoint) {
        let angle = atan2(firstPoint.x-secondPoint.x,
                          firstPoint.y-secondPoint.y)
        self.init(rad: Float(angle))
    }

    var sin: Float {
        _DarwinFoundation1.sin(Float(_rad))
    }

    var cos: Float {
        _DarwinFoundation1.cos(Float(_rad))
    }

    var tan: Float {
        _DarwinFoundation1.tan(Float(_rad))
    }

    static func + (lhs: RatAngle, rhs: RatAngle) -> RatAngle {
        return RatAngle(rad: lhs.rad + rhs.rad)
    }

    static func - (lhs: RatAngle, rhs: RatAngle) -> RatAngle {
        return RatAngle(rad: lhs.rad - rhs.rad)
    }

    static func * (lhs: RatAngle, rhs: Float) -> RatAngle {
        return RatAngle(rad: lhs.rad * rhs)
    }
}
