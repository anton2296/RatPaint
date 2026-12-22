import Metal
import simd

final class Drawer {
    let pixelFormat: MTLPixelFormat
    var settings: [BrushSetting: any BrushSettingResult] {
        didSet {
            var isNeedUpdateGeometry: Bool = false
            var isNeedUpdateRendering: Bool = false
            self.settings.keys.forEach { key in
                guard let new = self.settings[key],
                      let old = oldValue[key] else {
                    return
                }
                if new.isEqual(to: old) {
                    for relation in key.relations {
                        switch relation {
                        case .geometry:
                            isNeedUpdateGeometry = true
                        case .rendering:
                            isNeedUpdateRendering = true
                        }
                        if isNeedUpdateGeometry && isNeedUpdateRendering { break }
                    }
                }
            }
            if isNeedUpdateGeometry {
                self.updateGeometrySettings()
            }
            if isNeedUpdateRendering {
                self.updateRenderingSettings()
            }
        }
    }

    var color: SIMD4<Float> {
        get {
            self.brushRender.color
        }
        set {
            self.brushRender.color = newValue
        }
    }

    init?(
        pixelFormat: MTLPixelFormat,
        brushType: BrushType,
        settings: [BrushSetting: any BrushSettingResult]
    ) {
        self.pixelFormat = pixelFormat
        self.brushType = brushType
        self.settings = settings
        switch brushType {
        case .airbrush:
            guard let density = settings[.transparency] as? Float,
                  let thickness = settings[.thickness] as? Float else {
                return nil
            }
            self.brushRender = AirbrushRender(
                pixelFormat: pixelFormat,
                density: density
            )
            self.brushMesh = AirbrushMesh(
                thickness: thickness,
                radialSegments: 8
            )
        case .pan:
            guard let thickness = settings[.thickness] as? Float else {
                return nil
            }
            self.brushRender = PanRender(
                pixelFormat: pixelFormat
            )
            self.brushMesh = PanMesh(
                thickness: thickness,
                radialSegments: 8
            )
        }
    }

    func updateRenderingSettings() {
        switch brushType {
        case .airbrush:
            guard let thickness = settings[.thickness] as? Float else {
                return
            }
            self.brushMesh = AirbrushMesh(
                thickness: thickness,
                radialSegments: 8
            )
        case .pan:
            guard let thickness = settings[.thickness] as? Float else {
                return
            }
            self.brushMesh = PanMesh(
                thickness: thickness,
                radialSegments: 8
            )
        }
    }

    func updateGeometrySettings() {
        switch brushType {
        case .airbrush:
            if let panRender = self.brushRender as? AirbrushRender,
               let density = settings[.transparency] as? Float {
                panRender.density = density
            } else {
                
            }
        case .pan:
            break
        }
    }

    // points as x/y interval from 0 to 1 in current texture
    func draw(on texture: MTLTexture, from points: [SIMD2<Float>]) {
        let _vertices = self.brushMesh.generateMesh(from: points)
        let textureSize = SIMD2<Float>(
            Float(texture.width),
            Float(texture.height)
        )
        let vertices = _vertices.map { vertex in
            var vertex = vertex
            vertex.position = vertex.position / textureSize
            return vertex
        }
        
        self.brushRender.renderLineToTexture(
            vertices: vertices,
            targetTexture: texture
        )
    }
    
    private let brushType: BrushType
    private var brushMesh: BrushMesh
    private var brushRender: BrushRender
}
