import MetalKit

final class MetalUtils {
    static let shared = MetalUtils()
    private init() {}

    lazy var device = {
        guard let device = MTLCreateSystemDefaultDevice() else { fatalError() }
        return device
    }()
    lazy var library: MTLLibrary? = device.makeDefaultLibrary()
    lazy var textureLoader = MTKTextureLoader(device: device)
    lazy var commandQueue: MTLCommandQueue = {
        guard let commandQueue = device.makeCommandQueue() else { fatalError() }
        return commandQueue
    }()
    
    func makeEmpty2DTexture(with size: CGSize, pixelFormat: MTLPixelFormat) -> MTLTexture {
        let textureDescriptor = MTLTextureDescriptor()
        textureDescriptor.textureType = .type2D
        textureDescriptor.pixelFormat = pixelFormat
        textureDescriptor.width = Int(size.width)                // Width in pixels
        textureDescriptor.height = Int(size.height)              // Height in pixels
        textureDescriptor.usage = [.shaderRead, .shaderWrite, .renderTarget] // How you will use it

        // 3. Instantiate the empty texture
        guard let emptyTexture = MetalUtils.shared.device.makeTexture(descriptor: textureDescriptor) else {
            fatalError("Failed to create the texture")
        }
        return emptyTexture
    }
}
