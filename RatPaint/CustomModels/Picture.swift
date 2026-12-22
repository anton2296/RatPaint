import CoreGraphics
import Metal
import Foundation

struct Picture {
    let uuid: UUID = .init()
    var name: String
    var drawLayers: [DrawLayer]
    var previewChangeLayer: PreviewChangeLayer?
    let setting: PictureSetting

    var layers: [Layer] {
        if let previewChangeLayer = self.previewChangeLayer,
           let drawId = self.drawLayers.firstIndex(where: {
               layer in
               layer == previewChangeLayer.currentLayer
           }) {
            var layers: [Layer] = self.drawLayers
            
            layers.insert(
                previewChangeLayer,
                at: drawId + 1
            )
            
            return layers
        } else {
            return drawLayers
        }
    }

    init(name: String,
         layers: [DrawLayer] = [],
         pixelSize: CGSize,
         pixelFormat: MTLPixelFormat = .bgra8Unorm_srgb) {
        self.name = name
        self.drawLayers = layers
        self.setting = PictureSetting(
            pixelSize: pixelSize,
            pixelFormat: pixelFormat
        )
        self.drawLayers.append(.init())
    }
}

struct PictureSetting {
    var pixelSize: CGSize
    let pixelFormat: MTLPixelFormat
}
