import SwiftUI

struct HolstGesture: UIGestureRecognizerRepresentable {
    @Binding var transformation: Transformation
    @Binding var drawState: DrawState

    func makeCoordinator(converter: CoordinateSpaceConverter) -> HolstGestureRecognizerCoordinator {
        HolstGestureRecognizerCoordinator(
            transformation: $transformation,
            drawState: $drawState
        )
    }
    
    func makeUIGestureRecognizer(context: Context) -> some UIGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIGestureRecognizerType, context: Context) {
        switch context.coordinator.processingTouches(recognizer) {
        case .none:
            break
        case .transformChange(let newTransformation):
            self.transformation = newTransformation
        case .drowing(let drawState):
            self.drawState = drawState
        }
    }
}
