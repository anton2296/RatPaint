import Combine
import SwiftUI
import CoreGraphics
import simd

final class MainViewModel: ObservableObject {
    @Published var drawState: DrawState = .initial
    @Published var transformation: Transformation = Transformation()
    @Published var selectedColor: Color = .blue
    @Published var brushManager: BrushManager
    var pictureManager: PictureManager
    var drawCoordinator: DrawCoordinator? = nil
    let layerBlander: LayerBlander

    init(picture: Picture) {
        self.layerBlander = LayerBlander()!
        self.pictureManager = PictureManager(
            picture: picture,
            layerBlander: self.layerBlander
        )
        self.brushManager = BrushManager(pixelFormat: picture.setting.pixelFormat)
        self.drawCoordinator = DrawCoordinator(mainViewModel: self)
    }

    func viewOnAppear(with viewSize: CGSize) {
        let newAspectFitTransform = simd_float3x3.aspectFit(
            source: self.pictureManager.picture.setting.pixelSize,
            target: viewSize
        )
        let newTransformMatrix = newAspectFitTransform * self.transformation.transformMatrix

        self.transformation = Transformation(
            transformMatrix: newTransformMatrix,
            viewSize: viewSize
        )
    }

    func viewSizeIsChange(newViewSize: CGSize, oldViewSIze: CGSize) {
        let newAspectFitTransform = simd_float3x3.aspectFit(
            source: self.pictureManager.picture.setting.pixelSize,
            target: newViewSize
        )
        let inverseOldAspectFitTransform = simd_float3x3.inversiveAspectFit(
            source: self.pictureManager.picture.setting.pixelSize,
            target: oldViewSIze
        )
        
        let newTransformMatrix = newAspectFitTransform * inverseOldAspectFitTransform * self.transformation.transformMatrix

        self.transformation = Transformation(transformMatrix: newTransformMatrix, viewSize: newViewSize)
    }
}
