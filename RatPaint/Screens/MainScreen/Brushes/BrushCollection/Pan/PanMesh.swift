import simd

struct PanVertex: LineVertex {
    var position: SIMD2<Float>
}

final class PanMesh: BrushMesh {
    var thickness: Float
    var radialSegments: Int

    init(thickness: Float, radialSegments: Int = 8) {
        self.thickness = thickness
        self.radialSegments = radialSegments
    }

    private func generateCircle(center: SIMD2<Float>, radius: Float, segments: Int) -> [LineVertex] {
        var vertices: [LineVertex] = []
        vertices.reserveCapacity(segments * 3)
        
        for i in 0..<segments {
            let a0 = (Float(i) / Float(segments)) * (.pi * 2.0)
            let a1 = (Float(i + 1) / Float(segments)) * (.pi * 2.0)
            
            let p0 = center + SIMD2<Float>(cos(a0), sin(a0)) * radius
            let p1 = center + SIMD2<Float>(cos(a1), sin(a1)) * radius
            
            vertices.append(PanVertex(position: center))
            vertices.append(PanVertex(position: p0))
            vertices.append(PanVertex(position: p1))
        }
        return vertices
    }

    func generateMesh(from points: [SIMD2<Float>]) -> [LineVertex] {
        let thickness = self.thickness
        let radius = thickness * 0.5
        guard radius > 1e-5, !points.isEmpty else { return [] }
        
        // 1. Очистка от дубликатов и точек, слипшихся ближе чем на 15% от радиуса.
        // Это критически важно: если сегмент короче радиуса, на крутом повороте
        // внутренний угол уйдет дальше начала самого сегмента и сломает геометрию.
        let minSegmentLength = max(radius * 0.25, 1.0)
        var cleanPoints: [SIMD2<Float>] = [points[0]]
        
        for i in 1..<points.count {
            if simd_distance(points[i], cleanPoints.last!) >= minSegmentLength {
                cleanPoints.append(points[i])
            }
        }
        
        // Обязательно сохраняем точную последнюю координату пальца, если мы двигались
        if points.count > 1, let lastRaw = points.last, cleanPoints.last! != lastRaw {
            if cleanPoints.count == 1 {
                if simd_distance(cleanPoints[0], lastRaw) > 1e-3 {
                    cleanPoints.append(lastRaw)
                }
            } else {
                // Заменяем последнюю точку, чтобы кончик линии точно совпадал с пальцем
                cleanPoints[cleanPoints.count - 1] = lastRaw
            }
        }
        
        // 2. Если осталась всего одна точка — рисуем идеально ровный круг
        if cleanPoints.count == 1 {
            return generateCircle(center: cleanPoints[0], radius: radius, segments: 24)
        }
        
        // 3. Сглаживание траектории (Алгоритм Чайкина - 1 итерация)
        // Делает резкие углы движения пальца более плавными до этапа триангуляции
        let smoothedPoints = smoothChaikin(points: cleanPoints, minDistance: minSegmentLength * 0.5)
        
        // 4. Построение неперекрывающегося меша
        return buildNonOverlappingMesh(points: smoothedPoints, radius: radius)
    }

    // MARK: - Вспомогательные функции геометрии

    private func smoothChaikin(points: [SIMD2<Float>], minDistance: Float) -> [SIMD2<Float>] {
        guard points.count >= 3 else { return points }
        
        var result: [SIMD2<Float>] = [points[0]]
        result.reserveCapacity(points.count * 2)
        
        for i in 0..<(points.count - 1) {
            let p0 = points[i]
            let p1 = points[i + 1]
            
            let q = p0 * 0.75 + p1 * 0.25
            let r = p0 * 0.25 + p1 * 0.75
            
            if i > 0, simd_distance(result.last!, q) >= minDistance {
                result.append(q)
            }
            if i < points.count - 2, simd_distance(result.last!, r) >= minDistance {
                result.append(r)
            }
        }
        
        result.append(points.last!)
        return result
    }

    private func buildNonOverlappingMesh(points: [SIMD2<Float>], radius: Float) -> [LineVertex] {
        let segCount = points.count - 1
        var dirs = [SIMD2<Float>]()
        var lengths = [Float]()
        dirs.reserveCapacity(segCount)
        lengths.reserveCapacity(segCount)
        
        for i in 0..<segCount {
            let delta = points[i + 1] - points[i]
            let len = simd_length(delta)
            lengths.append(len)
            dirs.append(len > 1e-5 ? delta / len : SIMD2<Float>(1, 0))
        }
        
        // Перпендикуляры: Left (-y, x), Right (y, -x)
        func leftNorm(_ d: SIMD2<Float>) -> SIMD2<Float> { SIMD2<Float>(-d.y, d.x) }
        func rightNorm(_ d: SIMD2<Float>) -> SIMD2<Float> { SIMD2<Float>(d.y, -d.x) }
        
        // Хранилище для крайних точек каждого сегмента (уже скорректированных на внутренние углы)
        var segStartLeft  = [SIMD2<Float>](repeating: .zero, count: segCount)
        var segStartRight = [SIMD2<Float>](repeating: .zero, count: segCount)
        var segEndLeft    = [SIMD2<Float>](repeating: .zero, count: segCount)
        var segEndRight   = [SIMD2<Float>](repeating: .zero, count: segCount)
        
        // Инициализируем базовыми прямоугольниками
        for i in 0..<segCount {
            let l = leftNorm(dirs[i]) * radius
            let r = rightNorm(dirs[i]) * radius
            segStartLeft[i]  = points[i] + l
            segEndLeft[i]    = points[i + 1] + l
            segStartRight[i] = points[i] + r
            segEndRight[i]   = points[i + 1] + r
        }
        
        var vertices: [LineVertex] = []
        
        // 1. Обработка стыков (Joins) между сегментами i и i+1
        for i in 0..<(segCount - 1) {
            let p = points[i + 1]
            let d0 = dirs[i]
            let d1 = dirs[i + 1]
            
            // Векторное произведение в 2D показывает направление поворота:
            // cross > 0 -> поворот налево (левый край внутри, правый снаружи)
            // cross < 0 -> поворот направо (правый край внутри, левый снаружи)
            let cross = d0.x * d1.y - d0.y * d1.x
            let dot = simd_clamp(simd_dot(d0, d1), -1.0, 1.0)
            let angle = acos(dot)
            
            // Если сегменты почти коллинеарны, просто склеиваем их вершины без веера
            if abs(cross) < 1e-4 || angle < 0.02 {
                segEndLeft[i] = segStartLeft[i + 1]
                segEndRight[i] = segStartRight[i + 1]
                continue
            }
            
            // Расстояние от вершины p до точки пересечения внутренних краев: R * tan(angle / 2)
            let tanHalf = sqrt(max(0.0, (1.0 - dot) / (1.0 + dot + 1e-7)))
            let maxMiterProjection = min(lengths[i], lengths[i + 1]) * 0.48
            let miterDist = radius * tanHalf
            
            if cross > 0 {
                // ПОВОРОТ НАЛЕВО: Левый край внутренний, Правый — внешний (скругляем)
                let innerPoint: SIMD2<Float>
                if miterDist <= maxMiterProjection {
                    innerPoint = p + leftNorm(d0) * radius - d0 * miterDist
                } else {
                    // Защита от экстремально коротких сегментов или разворота на 180°
                    let bisector = simd_normalize(leftNorm(d0) + leftNorm(d1))
                    innerPoint = p + bisector * radius
                }
                
                // Сдвигаем внутренние углы обоих сегментов в общую точку пересечения!
                // Именно это гарантирует 0% наложений на внутреннем сгибе.
                segEndLeft[i] = innerPoint
                segStartLeft[i + 1] = innerPoint
                
                // Строим круглый веер с внешней (правой) стороны от p
                let r0 = rightNorm(d0)
                let r1 = rightNorm(d1)
                appendArcFan(
                    to: &vertices,
                    pivot: p,
                    startNormal: r0,
                    endNormal: r1,
                    radius: radius,
                    edgeOffset: 1.0,
                    clockwise: false
                )
                
            } else {
                // ПОВОРОТ НАПРАВО: Правый край внутренний, Левый — внешний (скругляем)
                let innerPoint: SIMD2<Float>
                if miterDist <= maxMiterProjection {
                    innerPoint = p + rightNorm(d0) * radius - d0 * miterDist
                } else {
                    let bisector = simd_normalize(rightNorm(d0) + rightNorm(d1))
                    innerPoint = p + bisector * radius
                }
                
                segEndRight[i] = innerPoint
                segStartRight[i + 1] = innerPoint
                
                // Строим круглый веер с внешней (левой) стороны от p
                let l0 = leftNorm(d0)
                let l1 = leftNorm(d1)
                appendArcFan(
                    to: &vertices,
                    pivot: p,
                    startNormal: l0,
                    endNormal: l1,
                    radius: radius,
                    edgeOffset: -1.0,
                    clockwise: true
                )
            }
        }
        
        // 2. Генерация треугольников для самих сегментов (с учетом центральной линии edgeOffset = 0)
        for i in 0..<segCount {
            let p0 = points[i]
            let p1 = points[i + 1]
            
            let sl = segStartLeft[i]
            let el = segEndLeft[i]
            let sr = segStartRight[i]
            let er = segEndRight[i]
            
            // Левая половина сегмента (от центра 0.0 к левому краю -1.0)
            vertices.append(PanVertex(position: p0))
            vertices.append(PanVertex(position: sl))
            vertices.append(PanVertex(position: el))
            
            vertices.append(PanVertex(position: p0))
            vertices.append(PanVertex(position: el))
            vertices.append(PanVertex(position: p1))
            
            // Правая половина сегмента (от центра 0.0 к правому краю +1.0)
            vertices.append(PanVertex(position: p0))
            vertices.append(PanVertex(position: er))
            vertices.append(PanVertex(position: sr))
            
            vertices.append(PanVertex(position: p0))
            vertices.append(PanVertex(position: p1))
            vertices.append(PanVertex(position: er))
        }
        
        // 3. Округлые шапочки на концах линии (Start Cap & End Cap)
        // Start Cap: полукруг в начале первого сегмента
        appendCap(
            to: &vertices,
            center: points[0],
            forward: -dirs[0], // Смотрим назад от первого сегмента
            radius: radius,
            isStartCap: true
        )
        
        // End Cap: полукруг в конце последнего сегмента
        appendCap(
            to: &vertices,
            center: points.last!,
            forward: dirs.last!, // Смотрим вперед по последнему сегменту
            radius: radius,
            isStartCap: false
        )
        
        return vertices
    }

    // Генерация сектора скругления на внешнем угле поворота
    private func appendArcFan(
        to vertices: inout [LineVertex],
        pivot: SIMD2<Float>,
        startNormal: SIMD2<Float>,
        endNormal: SIMD2<Float>,
        radius: Float,
        edgeOffset: Float,
        clockwise: Bool
    ) {
        let startAngle = atan2(startNormal.y, startNormal.x)
        var endAngle = atan2(endNormal.y, endNormal.x)
        
        if clockwise {
            if endAngle > startAngle { endAngle -= .pi * 2.0 }
        } else {
            if endAngle < startAngle { endAngle += .pi * 2.0 }
        }
        
        let totalAngle = abs(endAngle - startAngle)
        let steps = max(1, Int(ceil(totalAngle / (.pi / 12.0)))) // Шаг ~15 градусов
        
        for s in 0..<steps {
            let t0 = Float(s) / Float(steps)
            let t1 = Float(s + 1) / Float(steps)
            let a0 = startAngle + (endAngle - startAngle) * t0
            let a1 = startAngle + (endAngle - startAngle) * t1
            
            let p0 = pivot + SIMD2<Float>(cos(a0), sin(a0)) * radius
            let p1 = pivot + SIMD2<Float>(cos(a1), sin(a1)) * radius
            
            vertices.append(PanVertex(position: pivot,))
            vertices.append(PanVertex(position: p0))
            vertices.append(PanVertex(position: p1))
        }
    }

    // Генерация полукруглых окончаний линии с корректной интерполяцией edgeOffset (-1.0 и +1.0)
    private func appendCap(
        to vertices: inout [LineVertex],
        center: SIMD2<Float>,
        forward: SIMD2<Float>,
        radius: Float,
        isStartCap: Bool
    ) {
        // Для корректного градиента/антиалиасинга в шейдере делим полукруг на две четверти:
        // левую (edgeOffset = -1.0) и правую (edgeOffset = 1.0) относительно направления самой линии.
        let lineDir = isStartCap ? -forward : forward
        let leftN = SIMD2<Float>(-lineDir.y, lineDir.x)
        let rightN = SIMD2<Float>(lineDir.y, -lineDir.x)
        
        if isStartCap {
            // Левая четверть (от leftN до forward)
            appendArcFan(to: &vertices, pivot: center, startNormal: leftN, endNormal: forward, radius: radius, edgeOffset: -1.0, clockwise: false)
            // Правая четверть (от forward до rightN)
            appendArcFan(to: &vertices, pivot: center, startNormal: forward, endNormal: rightN, radius: radius, edgeOffset: 1.0, clockwise: false)
        } else {
            // Левая четверть (от leftN до forward)
            appendArcFan(to: &vertices, pivot: center, startNormal: leftN, endNormal: forward, radius: radius, edgeOffset: -1.0, clockwise: true)
            // Правая четверть (от forward до rightN)
            appendArcFan(to: &vertices, pivot: center, startNormal: forward, endNormal: rightN, radius: radius, edgeOffset: 1.0, clockwise: true)
        }
    }
    
    private func safeNormalize(_ v: SIMD2<Float>) -> SIMD2<Float> {
        let len = length(v)
        return len > 0.0001 ? v / len : SIMD2<Float>(1, 0)
    }
}
