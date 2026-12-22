import Metal

protocol BrushRender {
    var color: SIMD4<Float> { get set }
    
    func renderLineToTexture(vertices: [LineVertex],
                             targetTexture: MTLTexture)
}
