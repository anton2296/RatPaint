import SwiftUI

final class HolstGestureRecognizerCoordinator: NSObject, UIGestureRecognizerDelegate {
    private var state: State
    private let transformation: Binding<Transformation>
    private let drawState: Binding<DrawState>

    init(transformation: Binding<Transformation>,
         drawState: Binding<DrawState>,
         state: State = .chill) {
        self.transformation = transformation
        self.drawState = drawState
        self.state = state
    }

    enum State {
        case chill
        case drow
        case transform(prevTouches: TwoTouches,
                       prevTransform: Transformation?)
    }

    enum ProcessingTouchesResult {
        case none
        case transformChange(Transformation)
        case drowing(DrawState)
    }

    func processingTouches(_ recognizer: UIGestureRecognizer) -> ProcessingTouchesResult {
        switch recognizer.state {
        case .began:
            switch recognizer.numberOfTouches {
            case 1:
                self.state = .drow
                if let touch = getPoint(recognizer, from: 0) {
                    return .drowing(.began(startPoint: touch))
                } else {
                    return .none
                }
            case 2:
                self.state = .transform(
                    prevTouches: TwoTouches(recognizer: recognizer),
                    prevTransform: transformation.wrappedValue
                )
            default:
                self.state = .chill
            }
            return .none
        case .changed:
            switch state {
            case .transform(let prevTouches, let prevTransform):
                if recognizer.numberOfTouches < 2 {
                    return .none
                }
                let viewMaxPoint = CGPoint(
                    x: recognizer.view?.frame.size.width ?? 1,
                    y: recognizer.view?.frame.size.height ?? 1
                )
                let touches = TwoTouches(recognizer: recognizer)

                let newOffset = (
                    touches.center
                    - prevTouches.center
                ) / viewMaxPoint

                let newAngle =
                RatAngle(
                    firstPoint: touches.firstTouch,
                    secondPoint: touches.secondTouch
                ) -
                RatAngle(
                    firstPoint: prevTouches.firstTouch,
                    secondPoint: prevTouches.secondTouch
                )
                let newZoom = Float(
                    (touches.firstTouch - touches.secondTouch).length
                    / (prevTouches.firstTouch - prevTouches.secondTouch).length
                )
                let newCenter = touches.center / viewMaxPoint
                let newTransform = Transformation(
                    previosTransform: prevTransform,
                    center: newCenter,
                    angle: newAngle,
                    zoom: newZoom,
                    offset: newOffset,
                    viewSize: recognizer.view?.frame.size ?? .zero,
                )

                self.state = .transform(
                    prevTouches: touches,
                    prevTransform: newTransform)
                return .transformChange(newTransform)
            case .drow:
                if let touch = self.getPoint(recognizer, from: 0) {
                    return .drowing(.progress(newPoint: touch))
                } else {
                    return .none
                }
            case .chill: return .none
            }
        case .ended:
            switch state {
            case .drow:
                return .drowing(.end)
            default:
                self.state = .chill
                return .none
            }
        default:
            return .none
        }
    }

    private func getNormilazePoint(_ recognizer: UIGestureRecognizer, from id: Int) -> CGPoint? {
        guard id < recognizer.numberOfTouches,
            let frameSize = recognizer.view?.frame.size
        else { return nil }
    
        let touch = recognizer.location(ofTouch: id, in: recognizer.view)
        return CGPoint(
            x: touch.x / frameSize.width,
            y: 1 - touch.y / frameSize.height
        )
    }

    private func getPoint(_ recognizer: UIGestureRecognizer, from id: Int) -> CGPoint? {
        guard id < recognizer.numberOfTouches
        else { return nil }
    
        let touch = recognizer.location(ofTouch: id, in: recognizer.view)
        return CGPoint(
            x: touch.x,
            y: touch.y
        )
    }
}
