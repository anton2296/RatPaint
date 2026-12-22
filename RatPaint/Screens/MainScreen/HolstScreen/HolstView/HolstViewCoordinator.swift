import MetalKit
import simd

final class LayerBlander {
    private let device = MetalUtils.shared.device
    private let function: MTLFunction
    private let pipelineState: MTLComputePipelineState
    private let commandQueue: MTLCommandQueue

    init?() {
        guard let library = self.device.makeDefaultLibrary(),
              let function = library.makeFunction(name: "blendArgumentBuffers"),
              let pipelineState = try? self.device.makeComputePipelineState(function: function),
              let commandQueue = self.device.makeCommandQueue()
        else {
            print("Ошибка инициализации LayerBlander")
            return nil
        }
        self.function = function
        self.commandQueue = commandQueue
        self.pipelineState = pipelineState
    }

    // Структура параметров слоя на стороне Swift
    func blend(
        pictureSetting: PictureSetting,
        inputLayers: [Layer]
    ) -> MTLTexture? {
        let inputLayers = inputLayers.filter { $0.texture != nil }

        let layerCount = inputLayers.count

        // 1. Инициализация шейдера и конвейера

        let textureDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: pictureSetting.pixelFormat,
            width: Int(pictureSetting.pixelSize.width),
            height: Int(pictureSetting.pixelSize.height),
            mipmapped: false
        )
        textureDescriptor.usage = [.shaderRead, .shaderWrite]
        guard let resultTexture = device.makeTexture(descriptor: textureDescriptor) else { return nil }
        
        // 2. Создаем Argument Encoder на основе функции шейдера (индекс 0 — это buffer(0))
        let argumentEncoder = self.function.makeArgumentEncoder(bufferIndex: 0)

        guard let commandBuffer = commandQueue.makeCommandBuffer(),
              let computeEncoder = commandBuffer.makeComputeCommandEncoder() else { return nil }

        // 4. Создаем команды выполнения
        computeEncoder.setComputePipelineState(pipelineState)
        
        // Выделяем буфер под массив структур Layer для GPU
        let argumentBufferLength = argumentEncoder.encodedLength * max(layerCount, 1)
        guard let argumentBuffer = device.makeBuffer(length: argumentBufferLength, options: .storageModeShared) else { return nil }
        if layerCount > 0 {
            // 3. Заполняем Argument Buffer данными текстур и параметров
            for i in 0..<layerCount {
                // Смещаем указатель энкодера на позицию i-го элемента в массиве
                argumentEncoder.setArgumentBuffer(argumentBuffer, offset: argumentEncoder.encodedLength * i)
                
                // Привязываем текстуру (разрешение у каждой может быть любым)
                argumentEncoder.setTexture(inputLayers[i].texture, index: 0)
                
                // Привязываем скалярные параметры по их указанным [[id(X)]] в MSL
                let params = inputLayers[i].layerParams
                
                let opacityPointer = argumentEncoder.constantData(at: 1)
                opacityPointer.storeBytes(of: params.opacity, as: Float.self)
                
                let offsetPointer = argumentEncoder.constantData(at: 2)
                offsetPointer.storeBytes(of: params.offset, as: SIMD2<Float>.self)
                
                let scalePointer = argumentEncoder.constantData(at: 3)
                scalePointer.storeBytes(of: params.scale, as: SIMD2<Float>.self)
                
                let blendModePointer = argumentEncoder.constantData(at: 4)
                blendModePointer.storeBytes(of: params.blendMode.rawValue, as: UInt.self)
            }
        }

        computeEncoder.setBuffer(argumentBuffer, offset: 0, index: 0)

        // Передаем количество слоев
        var count = UInt32(layerCount)
        computeEncoder.setBytes(&count, length: MemoryLayout<UInt32>.size, index: 1)
        
        // Передаем выходную текстуру (холст)
        computeEncoder.setTexture(resultTexture, index: 0)

        // ВАЖНО для Argument Buffers: нужно явно указать Metal, какие текстуры используются внутри буфера
        for layer in inputLayers {
            if let texture = layer.texture {
                computeEncoder.useResource(texture, usage: .read)
            }
        }

        // 5. Запуск сетки потоков по размеру итогового холста (outTex)
        let threadsPerThreadgroup = MTLSize(width: 16, height: 16, depth: 1)
        let threadsPerGrid = MTLSize(width: resultTexture.width, height: resultTexture.height, depth: 1)
        computeEncoder.dispatchThreads(threadsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup)
        
        computeEncoder.endEncoding()
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
        return resultTexture
    }
}

final class HolstViewCoordinator: NSObject, MTKViewDelegate {
    let layerBlander: LayerBlander
    let pictureManager: PictureManager
    var transformation: Transformation
    var drawCount = 0

    var pipelineState: MTLRenderPipelineState?

    private let device: MTLDevice = MetalUtils.shared.device
    private let commandQueue: MTLCommandQueue = MetalUtils.shared.commandQueue
    private let library: MTLLibrary? = MetalUtils.shared.library
    private let textureLoader = MetalUtils.shared.textureLoader
    private var isLoaded: Bool = false
    private var resultTexture: MTLTexture?

    init(layerBlander: LayerBlander,
         pictureManager: PictureManager,
         transformation: Transformation) {
        self.pictureManager = pictureManager
        self.transformation = transformation
        self.layerBlander = layerBlander
        super.init()
    }

    func setupMetal(view: MTKView) {
        let pipelineDescriptor = MTLRenderPipelineDescriptor()
        pipelineDescriptor.vertexFunction = library?.makeFunction(name: "vertexHolst")
        pipelineDescriptor.fragmentFunction = library?.makeFunction(name: "fragmentHolst")
        pipelineDescriptor.colorAttachments[0].pixelFormat = view.colorPixelFormat

        self.pipelineState = try? device.makeRenderPipelineState(descriptor: pipelineDescriptor)
        
        guard let resultTexture = self.layerBlander.blend(
            pictureSetting: self.pictureManager.picture.setting,
            inputLayers: self.pictureManager.picture.layers
        ) else {
            return
        }
        self.resultTexture = resultTexture
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        print("drawableSizeWillChange \(size)")
        self.isLoaded = true
        view.setNeedsDisplay()
    }

    func draw(in view: MTKView) {
        self.drawCount = self.drawCount + 1
        if self.isLoaded == false { return }
        
        guard let resultTexture = self.layerBlander.blend(
            pictureSetting: self.pictureManager.picture.setting,
            inputLayers: self.pictureManager.picture.layers
        ) else {
            return
        }
        self.resultTexture = resultTexture
        
        guard let drawable = view.currentDrawable,
              let descriptor = view.currentRenderPassDescriptor,
              let pipelineState = pipelineState,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let renderEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor),
              let resultTexture = self.resultTexture else {
            return
        }

        // Draw Fullscreen Quad using texture data
        renderEncoder.setRenderPipelineState(pipelineState)

        // Fragment
        renderEncoder.setFragmentTexture(resultTexture, index: 0)

        // Vertex
        var uniforms = Uniforms(
            transformMatrix: self.transformation.transformMatrix,
            textureSize: SIMD2<Float>(Float(resultTexture.width), Float(resultTexture.height)),
            screenSize: SIMD2<Float>(Float(view.frame.width), Float(view.frame.height))
        )

        renderEncoder.setVertexBytes(
            &uniforms,
            length: MemoryLayout<Uniforms>.stride,
            index: 1
        )
 
        renderEncoder.drawPrimitives(
            type: .triangleStrip,
            vertexStart: 0,
            vertexCount: 4
        )

        renderEncoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
    }

    func getTiffOffset(source: CGImageSource) -> (x: Double, y: Double)? {
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
              let tiffProps = properties[kCGImagePropertyTIFFDictionary as String] as? [String: Any] else {
            return nil
        }
        
        let x = tiffProps[kCGImagePropertyTIFFXPosition as String] as? Double ?? 0.0
        let y = tiffProps[kCGImagePropertyTIFFYPosition as String] as? Double ?? 0.0
        return (x, y)
    }

    func extractPagesFromTiff(url: URL) -> [DrawLayer] {
        var layers = [DrawLayer]()
        
        // Create an image source from the file URL
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return []
        }
        
        // Get the total page count
        let pageCount = CGImageSourceGetCount(imageSource)
        
        // Loop through each page and extract the image
        for i in 0..<pageCount {
            let offset: SIMD2<Float>
            if let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, i, nil) as? [String: Any],
               let tiffProps = properties[kCGImagePropertyTIFFDictionary as String] as? [String: Any] {
                let x = tiffProps[kCGImagePropertyTIFFXPosition as String] as? Double ?? 0.0
                let y = tiffProps[kCGImagePropertyTIFFYPosition as String] as? Double ?? 0.0
                let xResolution = tiffProps[kCGImagePropertyTIFFXResolution as String] as? Double ?? 1
                let yResolution = tiffProps[kCGImagePropertyTIFFYResolution as String] as? Double ?? 1
                offset = .init(x: Float(x*xResolution), y: Float(y*yResolution))
            } else {
                offset = .zero
            }

            if let cgImage = CGImageSourceCreateImageAtIndex(imageSource, i, nil),
               let texture = try? textureLoader.newTexture(cgImage: cgImage, options: nil) {
                layers.append(
                    DrawLayer(
                        texture: texture,
                        layerParams: LayerParams(
                            offset: offset
                        )
                    )
                )
            }
        }

        return layers
    }
}




