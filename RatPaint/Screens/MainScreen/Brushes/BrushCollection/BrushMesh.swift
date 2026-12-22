import simd

protocol LineVertex {
    var position: SIMD2<Float> { get set } // Координаты точки на экране (в формате NDC Metal: от -1 до 1)
}

protocol BrushMesh {
    func generateMesh(from points: [SIMD2<Float>]) -> [LineVertex]
}
