import MetalKit

protocol Layer {
    var texture: MTLTexture? { get set }
    var layerParams: LayerParams { get }
}

final class PreviewChangeLayer: Layer {
    weak var currentLayer: DrawLayer?
    var texture: MTLTexture?
    var layerParams: LayerParams { currentLayer?.layerParams ?? LayerParams() }
    
    init(currentLayer: DrawLayer,
         texture: MTLTexture? = nil) {
        self.currentLayer = currentLayer
        self.texture = texture
    }
}

final class DrawLayer: Layer {
    let id: UUID
    var texture: MTLTexture?
    var layerParams: LayerParams
    
    init(id: UUID = .init(),
         texture: MTLTexture? = nil,
         layerParams: LayerParams = .init()) {
        self.id = id
        self.texture = texture
        self.layerParams = layerParams
    }
}

struct LayerParams {
    var opacity: Float = 1
    var blendMode: BlendMode = .normal
    var offset: SIMD2<Float> = .zero
    var scale: SIMD2<Float> = .one

    enum BlendMode: UInt {
        case normal = 1
        case multiply = 2
        case screen = 3
        case overlay = 4
        case darken = 5
        case lighten = 6
    }
}

extension DrawLayer: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

extension DrawLayer: Identifiable {}

extension DrawLayer: Equatable {
    static func == (lhs: DrawLayer, rhs: DrawLayer) -> Bool {
        lhs.id == rhs.id
    }
}
