import MetalKit
import Combine

protocol DrawDelegate: NSObject {
    func draw()
}

final class PictureManager: ObservableObject {
    var selectedLayerID: UUID?
    @Published var picture: Picture
    weak var drawDelegate: DrawDelegate?
    var selectedLayer: DrawLayer {
        self.picture.drawLayers.first(where: { $0.id == selectedLayerID }) ?? self.picture.drawLayers.first!
    }

    func getPreviewLayer() -> PreviewChangeLayer? {
        if self.picture.previewChangeLayer == nil {
            let layer = PreviewChangeLayer(currentLayer: self.selectedLayer)
            self.picture.previewChangeLayer = layer
            return layer
        } else {
            return nil
        }
    }

    func savePreviewLayer() {
        guard let previewChangeLayer = self.picture.previewChangeLayer else { return }
        if self.selectedLayer.texture != nil {
            let newTexture = self.layerBlander.blend(
                pictureSetting: self.picture.setting,
                inputLayers: [
                    self.selectedLayer,
                    previewChangeLayer
                ]
            )
            self.selectedLayer.texture = newTexture
        } else {
            self.selectedLayer.texture = previewChangeLayer.texture
        }
        self.picture.previewChangeLayer = nil
        self.drawDelegate?.draw()
    }

    init(picture: Picture,
         layerBlander: LayerBlander) {
        self.picture = picture
        self.layerBlander = layerBlander
    }

    func addNewLayer() {
        self.picture.drawLayers.append(
            DrawLayer()
        )
        self.drawDelegate?.draw()
    }

    func removeLayer(id: UUID) {
        self.picture.drawLayers.removeAll { layer in
            layer.id == id
        }
        self.drawDelegate?.draw()
    }

    private let layerBlander: LayerBlander
}
