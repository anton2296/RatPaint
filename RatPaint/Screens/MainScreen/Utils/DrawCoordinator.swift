import CoreGraphics
import Metal
import simd
import Combine

final class DrawCoordinator {
    init(mainViewModel: MainViewModel) {
        self.mainViewModel = mainViewModel
        self.subsToDrawState()
    }

    private func subsToDrawState() {
        self.mainViewModel?.$drawState.sink { [weak self] newState in
            guard let self else { return }
            switch (self.state, newState) {
            case (.initial, .began(let point)),
                 (.end, .began(let point)):
                self.startDraw(with: point)
            case (.began, .progress(let point)),
                 (.progress, .progress(let point)):
                self.beganDraw(with: point)
            case (.progress, .end):
                self.endDraw()
            case (.initial, .initial):
                break
            case (_, _):
                print("DrawCoordinator Error! wrong prev and current state combination \(self.state), \(newState)")
            }
            self.state = newState
        }
        .store(in: &cancellables)
    }
    
    private func startDraw(with point: CGPoint) {
        if !self.points.isEmpty { print("DrawCoordinator start draw with non empty points") }
        guard let vm = self.mainViewModel else {
            print("call draw metod before setUp pictureManager")
            return
        }
        vm.brushManager.drawer?.color = vm.selectedColor.rgba
        self.points = [point]
        self.tempLayer = self.mainViewModel?.pictureManager.getPreviewLayer()
    }

    private func beganDraw(with newPoint: CGPoint) {
        self.points.append(newPoint)
        self.draw()
    }

    private func endDraw() {
        self.points.removeAll()
        self.mainViewModel?.pictureManager.savePreviewLayer()
    }

    private func draw() {
        guard let vm = self.mainViewModel else {
            print("call draw metod before setUp pictureManager")
            return
        }
        let frameSize = vm.transformation.viewSize
        let pixelSize = vm.pictureManager.picture.setting.pixelSize
        let inverseTransform = vm.transformation.transformMatrix.inverse
        let points: [SIMD2<Float>] = self.points.map { point in
            self.convertScreenPointToTexturePixels(
                screenPoint: point,
                viewSize: frameSize,
                textureSize: pixelSize,
                inverseTransform: inverseTransform
            )
        }

        let targetTexture: MTLTexture
        if let texture = self.tempLayer?.texture {
            targetTexture = texture
        } else {
            let setting = vm.pictureManager.picture.setting
            targetTexture = MetalUtils.shared.makeEmpty2DTexture(
                with: setting.pixelSize,
                pixelFormat: setting.pixelFormat
            )
            self.tempLayer?.texture = targetTexture
        }
        
        vm.brushManager.drawer?.draw(on: targetTexture, from: points)

        self.tempLayer?.texture = targetTexture

        vm.pictureManager.drawDelegate?.draw()
    }

    private func convertScreenPointToTexturePixels(
        screenPoint: CGPoint,
        viewSize: CGSize,
        textureSize: CGSize,
        inverseTransform: simd_float3x3
    ) -> SIMD2<Float> {
        let screenVector = simd_float3(
            Float(screenPoint.x - viewSize.width/2),
            Float(viewSize.height/2 - screenPoint.y),
            1.0
        )

        let localVector = inverseTransform * screenVector

        let localPointInPoints = SIMD2<Float>(
            x: localVector.x,
            y: localVector.y
        )
        
        let texturePixel = localPointInPoints * 2

        return texturePixel
    }

    private var tempLayer: PreviewChangeLayer?
    
    private var points: [CGPoint] = []
    private var state: DrawState = .initial

    private var cancellables = Set<AnyCancellable>()
    private weak var mainViewModel: MainViewModel?
}
