import CoreGraphics

enum DrawState: Equatable {
    case began(startPoint: CGPoint)
    case progress(newPoint: CGPoint)
    case end
    case initial
}
