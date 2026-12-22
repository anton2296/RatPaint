import Foundation
import UIKit

struct TwoTouches {
    let firstTouch: CGPoint
    let secondTouch: CGPoint
    
    init(_ firstTouch: CGPoint, _ secondTouch: CGPoint) {
        self.firstTouch = firstTouch
        self.secondTouch = secondTouch
    }

    init(recognizer: UIGestureRecognizer) {
        self.firstTouch = recognizer.location(ofTouch: 0, in: recognizer.view)
        self.secondTouch = recognizer.location(ofTouch: 1, in: recognizer.view)
    }

    var center: CGPoint {
        (firstTouch + secondTouch) / 2
    }
}
