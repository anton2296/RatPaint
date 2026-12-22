import Metal

final class AirbrushRender: BrushRender {
    struct LineUniforms {
        let color: SIMD4<Float>
        let density: Float
    }
    
    var color: SIMD4<Float> = .zero
    var density: Float

    func renderLineToTexture(vertices: [LineVertex],
                             targetTexture: MTLTexture) {
        guard let vertices = vertices as? [AirbrushVertex] else { return }
        if vertices.isEmpty {
            return
        }

        // 1. Создаем буфер вершин из массива треугольников
        let bufferSize = vertices.count * MemoryLayout<LineVertex>.stride
        guard let vertexBuffer = MetalUtils.shared.device.makeBuffer(bytes: vertices, length: bufferSize, options: []) else { return }
        
        // 2. Настраиваем дескриптор прохода рендеринга
        let renderPassDescriptor = MTLRenderPassDescriptor()
        renderPassDescriptor.colorAttachments[0].texture = targetTexture // Указываем ТЕКСТУРУ как цель рисования
        
        // ВАЖНО: .load сохраняет то, что уже было нарисовано на текстуре ранее
        renderPassDescriptor.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        renderPassDescriptor.colorAttachments[0].loadAction = .clear
        // ВАЖНО: .store приказывает видеокарте сохранить новые треугольники в текстуру
        renderPassDescriptor.colorAttachments[0].storeAction = .store
        
        // 3. Создаем командный буфер и энкодер
        guard let commandQueue = MetalUtils.shared.device.makeCommandQueue(),
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let renderEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else { return }
        
        // 4. Передаем конвейер и данные в шейдер
        renderEncoder.setRenderPipelineState(self.state) // Конвейер рисования линии
        renderEncoder.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
        
        // Передаем настройки цвета и плотности спрея баллончика
        var uniforms = LineUniforms(color: color, density: density)
        renderEncoder.setFragmentBytes(&uniforms, length: MemoryLayout<LineUniforms>.stride, index: 0)
        
        // 5. Рисуем! Metal превратит треугольники в пиксели и запишет в targetTexture
        // renderEncoder.setCullMode(.none)
        renderEncoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: vertices.count)
        
        // 6. Завершаем работу и отправляем команду на GPU
        renderEncoder.endEncoding()
        commandBuffer.commit() // Команда выполняется мгновенно в фоне
        commandBuffer.waitUntilCompleted()
    }

    init(pixelFormat: MTLPixelFormat,
         density: Float) {
        self.density = density
        // 1. Загружаем шейдеры из вашего .metal файла
        guard let vertexShader = MetalUtils.shared.library?.makeFunction(name: "airbrushVertexMain"),
              let fragmentShader = MetalUtils.shared.library?.makeFunction(name: "airbrushFragment") else { fatalError() }
    
        // 2. Создаем дескриптор (конфигурацию) конвейера
        let pipelineDescriptor = MTLRenderPipelineDescriptor()
        pipelineDescriptor.vertexFunction = vertexShader
        pipelineDescriptor.fragmentFunction = fragmentShader
        
        // ВАЖНО: формат пикселей должен совпадать с форматом текстуры, в которую вы сохраняете линию!
        pipelineDescriptor.colorAttachments[0].pixelFormat = pixelFormat
        
        // 3. Настраиваем БЛЕНДИНГ (чтобы баллончик был прозрачным и плавно наслаивался)
        let colorAttachment = pipelineDescriptor.colorAttachments[0]!
        colorAttachment.isBlendingEnabled = true
        colorAttachment.rgbBlendOperation = .add
        colorAttachment.sourceRGBBlendFactor = .one       // Умножать новый цвет на его альфу
        colorAttachment.destinationRGBBlendFactor = .oneMinusSourceAlpha // Умножать старый цвет на (1 - альфа нового)

        colorAttachment.alphaBlendOperation = .add
        colorAttachment.sourceAlphaBlendFactor = .one
        colorAttachment.destinationAlphaBlendFactor = .one
        
        // 4. Описываем формат структуры LineVertex (Vertex Descriptor)
        // Это нужно, чтобы Metal понимал, где в памяти лежат position, edgeOffset и opacity
        let vertexDescriptor = MTLVertexDescriptor()
        
        // Атрибут 0: position (float2 в Metal соответствует .float2 в Swift)
        vertexDescriptor.attributes[0].format = .float2
        vertexDescriptor.attributes[0].offset = 0
        vertexDescriptor.attributes[0].bufferIndex = 0
        
        // Атрибут 1: edgeOffset (float в Metal соответствует .float)
        vertexDescriptor.attributes[1].format = .float
        vertexDescriptor.attributes[1].offset = MemoryLayout<SIMD2<Float>>.stride // Смещение равно размеру position
        vertexDescriptor.attributes[1].bufferIndex = 0
        
//        // Атрибут 2: opacity (float в Metal)
//        vertexDescriptor.attributes[2].format = .float
//        vertexDescriptor.attributes[2].offset = MemoryLayout<SIMD2<Float>>.stride + MemoryLayout<Float>.stride
//        vertexDescriptor.attributes[2].bufferIndex = 0
        
        // Шаг (размер всей одной структуры LineVertex в байтах)
        vertexDescriptor.layouts[0].stride = MemoryLayout<LineVertex>.stride
        
        pipelineDescriptor.vertexDescriptor = vertexDescriptor
        
        // 5. Компилируем дескриптор в готовый linePipelineState на видеокарте
        do {
            self.state = try MetalUtils.shared.device.makeRenderPipelineState(descriptor: pipelineDescriptor)
        } catch {
            fatalError("Ошибка создания конвейера линии: \(error)")
        }
    }

    private let state: MTLRenderPipelineState
}
