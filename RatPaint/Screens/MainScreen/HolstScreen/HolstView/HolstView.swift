import MetalKit
import SwiftUI

extension MTKView: DrawDelegate {}

struct HolstView: UIViewRepresentable {
    @Environment(\.self) var environment
    let pictureManager: PictureManager
    let layerBlander: LayerBlander
    @Binding var transformation: Transformation

    func makeCoordinator() -> HolstViewCoordinator {
        HolstViewCoordinator(layerBlander: self.layerBlander,
                             pictureManager: self.pictureManager,
                             transformation: self.transformation)
    }

    // Creating the wrapped MTKView
    func makeUIView(context: Context) -> MTKView {
        let mtkView = MTKView()
        mtkView.device = MTLCreateSystemDefaultDevice()
        mtkView.delegate = context.coordinator
        mtkView.backgroundColor = .clear
        mtkView.isOpaque = false
        mtkView.layer.isOpaque = false
        mtkView.clearColor = .init(red: 0.35, green: 0.35, blue: 0.35, alpha: 0)

        // Ensure the texture can be rendered into
        mtkView.framebufferOnly = false

        // Tells the view to only draw when explicitly notified or updated
        // mtkView.isPaused = true
        mtkView.enableSetNeedsDisplay = true
        self.pictureManager.drawDelegate = mtkView

        context.coordinator.setupMetal(view: mtkView)
        return mtkView
    }

    // Called when the view needs to be updated, incl. because the value of the
    // Binding changed. It gives us a chance to call draw() which in turn will
    // call draw(in:) on the delegate.
    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.transformation = self.transformation
        view.draw()
    }
}
