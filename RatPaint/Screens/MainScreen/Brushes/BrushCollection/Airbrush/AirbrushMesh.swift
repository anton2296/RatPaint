import simd

struct AirbrushVertex: LineVertex {
    var position: SIMD2<Float>
    var edgeOffset: Float       // Метка края: -1.0 для левого края линии, 1.0 для правого, 0.0 для центра
}

final class AirbrushMesh: BrushMesh {
    var thickness: Float
    var radialSegments: Int

    init(thickness: Float, radialSegments: Int = 8) {
        self.thickness = thickness
        self.radialSegments = radialSegments
    }

    private func generateCircle(center: SIMD2<Float>, radius: Float, segments: Int) -> [AirbrushVertex] {
        var vertices: [AirbrushVertex] = []
        vertices.reserveCapacity(segments * 3)
        
        for i in 0..<segments {
            let a0 = (Float(i) / Float(segments)) * (.pi * 2.0)
            let a1 = (Float(i + 1) / Float(segments)) * (.pi * 2.0)
            
            let p0 = center + SIMD2<Float>(cos(a0), sin(a0)) * radius
            let p1 = center + SIMD2<Float>(cos(a1), sin(a1)) * radius
            
            vertices.append(AirbrushVertex(position: center, edgeOffset: 0.0))
            vertices.append(AirbrushVertex(position: p0, edgeOffset: 1.0))
            vertices.append(AirbrushVertex(position: p1, edgeOffset: 1.0))
        }
        return vertices
    }
    
    func generateMesh1(from points: [SIMD2<Float>]) -> [LineVertex] {
        var filteredPoints: [SIMD2<Float>] = []
        for pt in points {
            if let last = filteredPoints.last {
                // Жесткий числовой порог: точки ближе 2 пикселей склеиваем,
                // чтобы гарантировать не-нулевые векторы
                if distance(last, pt) != 0 {
                    filteredPoints.append(pt)
                }
            } else {
                filteredPoints.append(pt)
            }
        }
        
        guard filteredPoints.count > 1 else { return [] }
        
        var result: [AirbrushVertex] = []
        let radius = thickness / 2.0
        
        func addTriangle(_ v1: AirbrushVertex, _ v2: AirbrushVertex, _ v3: AirbrushVertex) {
            result.append(v1); result.append(v2); result.append(v3)
        }
        
        // Предрасчет направлений
        var segNormals: [SIMD2<Float>] = []
        var segDirs: [SIMD2<Float>] = []
        for i in 0..<(filteredPoints.count - 1) {
            let dir = safeNormalize(filteredPoints[i+1] - filteredPoints[i])
            segDirs.append(dir)
            segNormals.append(SIMD2<Float>(-dir.y, dir.x))
        }
        
        // --- 1. НАЧАЛЬНЫЙ НАКОНЕЧНИК (START CAP) ---
        let pStart = filteredPoints[0]
        let startDir = segDirs[0]
        let startBaseAngle = atan2(-startDir.y, -startDir.x)
        let startAngleFrom = startBaseAngle - .pi / 2
        let startAngleTo = startBaseAngle + .pi / 2
        var currentStartAngle = startAngleFrom
        let startStep = (startAngleTo - startAngleFrom) / Float(radialSegments)
        
        for _ in 0..<radialSegments {
            let nextAngle = currentStartAngle + startStep
            let r1 = SIMD2<Float>(cos(currentStartAngle), sin(currentStartAngle))
            let r2 = SIMD2<Float>(cos(nextAngle), sin(nextAngle))
            addTriangle(
                AirbrushVertex(position: pStart, edgeOffset: 0.0),
                AirbrushVertex(position: pStart + r1 * radius, edgeOffset: 1.0),
                AirbrushVertex(position: pStart + r2 * radius, edgeOffset: 1.0)
            )
            currentStartAngle = nextAngle
        }
        
        // --- 2. ОСНОВНОЕ ТЕЛО И СТЫКИ ---
        var prevLeftEnd: SIMD2<Float>? = nil
        var prevRightEnd: SIMD2<Float>? = nil
        
        for i in 0..<(filteredPoints.count - 1) {
            let pCurr = filteredPoints[i]
            let pNext = filteredPoints[i+1]
            let n = segNormals[i]
            
            let leftStart = pCurr + n * radius
            let rightStart = pCurr - n * radius
            let leftEnd = pNext + n * radius
            let rightEnd = pNext - n * radius
            
            if i > 0, let pLeftStartPrev = prevLeftEnd, let pRightStartPrev = prevRightEnd {
                let dir1 = segDirs[i-1]
                let dir2 = segDirs[i]
                let n1 = segNormals[i-1]
                let n2 = segNormals[i]
                
                let dotProduct = dot(dir1, dir2)
                
                // Если угол острый (разворот сильнее чем на 90 градусов, dot < 0)
                // Мы ВООБЩЕ не считаем miterLength во избежание Infinity
                if dotProduct < 0.0 {
                    let crossProduct = dir1.x * dir2.y - dir1.y * dir2.x
                    
                    // Определяем стартовую и финишную нормаль для веера скругления
                    // Если поворот влево (cross >= 0) — скругляем ПРАВУЮ сторону (минус нормали)
                    // Если поворот вправо (cross < 0) — скругляем ЛЕВУЮ сторону (плюс нормали)
                    let startNormalVec = crossProduct >= 0 ? -n1 : n1
                    let endNormalVec   = crossProduct >= 0 ? -n2 : n2
                    
                    let steps = max(2, radialSegments)
                    
                    // Генерируем дугу скругления через линейную интерполяцию векторов
                    for step in 0..<steps {
                        let t1 = Float(step) / Float(steps)
                        let t2 = Float(step + 1) / Float(steps)
                        
                        // Интерполируем направления векторов нормалей (LERP)
                        let mixed1 = mix(startNormalVec, endNormalVec, t: t1)
                        let mixed2 = mix(startNormalVec, endNormalVec, t: t2)
                        
                        // Безопасно нормализуем их — они автоматически встанут на идеальную окружность!
                        let r1 = safeNormalize(mixed1)
                        let r2 = safeNormalize(mixed2)
                        
                        // Рисуем треугольник веера от центра pCurr к краям
                        // Меняем порядок вершин (Winding Order) в зависимости от знака поворота, чтобы не вывернуло наизнанку
                        if crossProduct >= 0 {
                            addTriangle(
                                AirbrushVertex(position: pCurr, edgeOffset: 0.0),
                                AirbrushVertex(position: pCurr + r1 * radius, edgeOffset: 1.0),
                                AirbrushVertex(position: pCurr + r2 * radius, edgeOffset: 1.0)
                            )
                        } else {
                            addTriangle(
                                AirbrushVertex(position: pCurr, edgeOffset: 0.0),
                                AirbrushVertex(position: pCurr + r2 * radius, edgeOffset: 1.0),
                                AirbrushVertex(position: pCurr + r1 * radius, edgeOffset: 1.0)
                            )
                        }
                    }
                    
                    // Закрываем внутренние стыки простыми треугольниками к центру pCurr, чтобы убрать дыры в геометрии
                    addTriangle(
                        AirbrushVertex(position: pLeftStartPrev, edgeOffset: 1.0),
                        AirbrushVertex(position: pCurr, edgeOffset: 0.0),
                        AirbrushVertex(position: leftStart, edgeOffset: 1.0)
                    )
                    addTriangle(
                        AirbrushVertex(position: pRightStartPrev, edgeOffset: 1.0),
                        AirbrushVertex(position: pCurr, edgeOffset: 0.0),
                        AirbrushVertex(position: rightStart, edgeOffset: 1.0)
                    )
                    
                } else {
                    // БЕЗОПАСНЫЙ ПЛАВНЫЙ ПОВОРОТ (Угол тупой, косинус > 0, деления на ноль нет)
                    let tangent = safeNormalize(dir1 + dir2)
                    let miter = SIMD2<Float>(-tangent.y, tangent.x)
                    
                    let cosHalfAngle = dot(miter, n1)
                    let miterLength = radius / cosHalfAngle
                    
                    let crossProduct = dir1.x * dir2.y - dir1.y * dir2.x
                    
                    if crossProduct >= 0 {
                        let innerMiterPoint = pCurr + miter * miterLength
                        addTriangle(
                            AirbrushVertex(position: pLeftStartPrev, edgeOffset: 1.0),
                            AirbrushVertex(position: innerMiterPoint, edgeOffset: cosHalfAngle),
                            AirbrushVertex(position: leftStart, edgeOffset: 1.0)
                        )
                        
                        let startAngle = atan2(-n1.y, -n1.x)
                        var endAngle = atan2(-n2.y, -n2.x)
                        if endAngle < startAngle { endAngle += .pi * 2 }
                        
                        let steps = radialSegments
                        var currentAngle = startAngle
                        let angleStep = (endAngle - startAngle) / Float(steps)
                        
                        for _ in 0..<steps {
                            let nextAngle = currentAngle + angleStep
                            let r1 = SIMD2<Float>(cos(currentAngle), sin(currentAngle))
                            let r2 = SIMD2<Float>(cos(nextAngle), sin(nextAngle))
                            addTriangle(
                                AirbrushVertex(position: pCurr, edgeOffset: 0.0),
                                AirbrushVertex(position: pCurr + r1 * radius, edgeOffset: 1.0),
                                AirbrushVertex(position: pCurr + r2 * radius, edgeOffset: 1.0)
                            )
                            currentAngle = nextAngle
                        }
                    } else {
                        let innerMiterPointRight = pCurr - miter * miterLength
                        addTriangle(
                            AirbrushVertex(position: pRightStartPrev, edgeOffset: 1.0),
                            AirbrushVertex(position: innerMiterPointRight, edgeOffset: cosHalfAngle),
                            AirbrushVertex(position: rightStart, edgeOffset: 1.0)
                        )
                        
                        let startAngle = atan2(n1.y, n1.x)
                        var endAngle = atan2(n2.y, n2.x)
                        if endAngle > startAngle { endAngle -= .pi * 2 }
                        
                        let steps = radialSegments
                        var currentAngle = startAngle
                        let angleStep = (endAngle - startAngle) / Float(steps)
                        
                        for _ in 0..<steps {
                            let nextAngle = currentAngle + angleStep
                            let r1 = SIMD2<Float>(cos(currentAngle), sin(currentAngle))
                            let r2 = SIMD2<Float>(cos(nextAngle), sin(nextAngle))
                            addTriangle(
                                AirbrushVertex(position: pCurr, edgeOffset: 0.0),
                                AirbrushVertex(position: pCurr + r2 * radius, edgeOffset: 1.0),
                                AirbrushVertex(position: pCurr + r1 * radius, edgeOffset: 1.0)
                            )
                            currentAngle = nextAngle
                        }
                    }
                }
            }
            
            // Рисуем базовые треугольники прямоугольного сегмента
            addTriangle(
                AirbrushVertex(position: leftStart, edgeOffset: 1.0),
                AirbrushVertex(position: rightStart, edgeOffset: 1.0),
                AirbrushVertex(position: leftEnd, edgeOffset: 1.0)
            )
            addTriangle(AirbrushVertex(position: rightStart, edgeOffset: 1.0), AirbrushVertex(position: rightEnd, edgeOffset: 1.0), AirbrushVertex(position: leftEnd, edgeOffset: 1.0))
            
            // Центральная продольная нарезка для градиента спрея
            let centerStart = pCurr
            let centerEnd = pNext
            addTriangle(
                AirbrushVertex(position: leftStart, edgeOffset: 1.0),
                AirbrushVertex(position: centerStart, edgeOffset: 0.0),
                AirbrushVertex(position: leftEnd, edgeOffset: 1.0)
            )
            addTriangle(
                AirbrushVertex(position: centerStart, edgeOffset: 0.0),
                AirbrushVertex(position: centerEnd, edgeOffset: 0.0),
                AirbrushVertex(position: leftEnd, edgeOffset: 1.0)
            )
            addTriangle(
                AirbrushVertex(position: centerStart, edgeOffset: 0.0),
                AirbrushVertex(position: rightStart, edgeOffset: 1.0),
                AirbrushVertex(position: centerEnd, edgeOffset: 0.0)
            )
            addTriangle(
                AirbrushVertex(position: rightStart, edgeOffset: 1.0),
                AirbrushVertex(position: rightEnd, edgeOffset: 1.0),
                AirbrushVertex(position: centerEnd, edgeOffset: 0.0)
            )
            prevLeftEnd = leftEnd
            prevRightEnd = rightEnd
        }
        // --- 3. КОНЕЧНЫЙ НАКОНЕЧНИК (END CAP) ---
        let pEnd = filteredPoints[filteredPoints.count - 1]
        let lastDir = segDirs[segDirs.count - 1]
        let endBaseAngle = atan2(lastDir.y, lastDir.x)
        let endAngleFrom = endBaseAngle - .pi / 2
        let endAngleTo = endBaseAngle + .pi / 2
        var currentEndAngle = endAngleFrom
        let endStep = (endAngleTo - endAngleFrom) / Float(radialSegments)
        for _ in 0..<radialSegments {
            let nextAngle = currentEndAngle + endStep
            let r1 = SIMD2(cos(currentEndAngle), sin(currentEndAngle))
            let r2 = SIMD2(cos(nextAngle), sin(nextAngle))
            addTriangle(
                AirbrushVertex(position: pEnd, edgeOffset: 0.0),
                AirbrushVertex(position: pEnd + r2 * radius, edgeOffset: 1.0),
                AirbrushVertex(position: pEnd + r1 * radius, edgeOffset: 1.0)
            )
            currentEndAngle = nextAngle
        }
        return result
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

    private func buildNonOverlappingMesh(points: [SIMD2<Float>], radius: Float) -> [AirbrushVertex] {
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
        
        var vertices: [AirbrushVertex] = []
        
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
            vertices.append(AirbrushVertex(position: p0, edgeOffset: 0.0))
            vertices.append(AirbrushVertex(position: sl, edgeOffset: -1.0))
            vertices.append(AirbrushVertex(position: el, edgeOffset: -1.0))
            
            vertices.append(AirbrushVertex(position: p0, edgeOffset: 0.0))
            vertices.append(AirbrushVertex(position: el, edgeOffset: -1.0))
            vertices.append(AirbrushVertex(position: p1, edgeOffset: 0.0))
            
            // Правая половина сегмента (от центра 0.0 к правому краю +1.0)
            vertices.append(AirbrushVertex(position: p0, edgeOffset: 0.0))
            vertices.append(AirbrushVertex(position: er, edgeOffset: 1.0))
            vertices.append(AirbrushVertex(position: sr, edgeOffset: 1.0))
            
            vertices.append(AirbrushVertex(position: p0, edgeOffset: 0.0))
            vertices.append(AirbrushVertex(position: p1, edgeOffset: 0.0))
            vertices.append(AirbrushVertex(position: er, edgeOffset: 1.0))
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
        to vertices: inout [AirbrushVertex],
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
            
            vertices.append(AirbrushVertex(position: pivot, edgeOffset: 0.0))
            vertices.append(AirbrushVertex(position: p0, edgeOffset: edgeOffset))
            vertices.append(AirbrushVertex(position: p1, edgeOffset: edgeOffset))
        }
    }

    // Генерация полукруглых окончаний линии с корректной интерполяцией edgeOffset (-1.0 и +1.0)
    private func appendCap(
        to vertices: inout [AirbrushVertex],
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

