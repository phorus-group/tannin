import Foundation
import Metal
import MetalFX

public enum MacLoad {
    static let lights = 250
    static let layers = 3

    static let source = """
    #include <metal_stdlib>
    using namespace metal;
    struct Corner { float4 position [[position]]; float2 uv; };
    struct Surface { float4 color [[color(0)]]; float4 normal [[color(1)]]; };
    vertex Corner corner(uint id [[vertex_id]], uint layer [[instance_id]]) {
        float2 uv = float2((id << 1) & 2, id & 2);
        Corner out;
        out.position = float4(uv * 2 - 1, 0.9 - 0.1 * layer, 1);
        out.uv = uv;
        return out;
    }
    fragment Surface surface(Corner in [[stage_in]], texture2d_array<float> maps [[texture(0)]]) {
        constexpr sampler wrap(filter::linear, mip_filter::linear, address::repeat, max_anisotropy(8));
        float2 uv = in.uv * float2(9, 7) + in.position.z;
        float4 height = maps.sample(wrap, uv, 0);
        uv += (height.xy - 0.5) * 0.05;
        Surface out;
        out.color = maps.sample(wrap, uv, 1) * maps.sample(wrap, uv * 3, 2);
        out.normal = float4(normalize(maps.sample(wrap, uv, 3).xyz - 0.5), height.w);
        return out;
    }
    fragment float4 light(Corner in [[stage_in]], texture2d<float> color [[texture(0)]], texture2d<float> normal [[texture(1)]],
                          depth2d<float> shadow [[texture(2)]], constant uint &lights [[buffer(0)]]) {
        constexpr sampler near(filter::nearest);
        constexpr sampler compare(filter::linear, compare_func::less);
        float3 albedo = color.sample(near, in.uv).rgb, n = normal.sample(near, in.uv).xyz, sum = 0;
        float3 place = float3(in.uv * 10, n.z);
        for (uint i = 0; i < lights; i++) {
            float3 to = float3(sin(i * 1.7) * 5 + 5, cos(i * 2.3) * 5 + 5, 2) - place;
            float far = dot(to, to);
            float3 l = to / sqrt(far), h = normalize(l + float3(0, 0, 1));
            float lit = i % 8 == 0 ? shadow.sample_compare(compare, in.uv + l.xy * 0.01, 0.5) : 1;
            sum += lit * (albedo * max(dot(n, l), 0.0) + pow(max(dot(n, h), 0.0), 32.0)) / (1 + far);
        }
        return float4(sum, 1);
    }
    fragment float4 finish(Corner in [[stage_in]], texture2d<float> lit [[texture(0)]]) {
        constexpr sampler near(filter::linear, address::clamp_to_edge);
        float2 texel = 1.0 / float2(lit.get_width(), lit.get_height());
        float3 sum = 0;
        for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) sum += lit.sample(near, in.uv + texel * float2(x, y) * 2).rgb;
        sum /= 25;
        float3 c = lit.sample(near, in.uv).rgb + sum * 0.2;
        return float4(c / (1 + c), 1);
    }
    """

    final class Scene {
        let device: MTLDevice
        let queue: MTLCommandQueue
        let surface: MTLRenderPipelineState
        let light: MTLRenderPipelineState
        let finish: MTLRenderPipelineState
        let depth: MTLDepthStencilState
        let maps: MTLTexture
        let shadow: MTLTexture

        init?() {
            guard let device = MTLCreateSystemDefaultDevice(), MTLFXSpatialScalerDescriptor.supportsDevice(device),
                  let queue = device.makeCommandQueue(), let library = try? device.makeLibrary(source: MacLoad.source, options: nil) else { return nil }
            self.device = device
            self.queue = queue
            func pipeline(_ fragment: String, _ formats: [MTLPixelFormat], depth: Bool) -> MTLRenderPipelineState? {
                let d = MTLRenderPipelineDescriptor()
                d.vertexFunction = library.makeFunction(name: "corner")
                d.fragmentFunction = library.makeFunction(name: fragment)
                for (index, format) in formats.enumerated() { d.colorAttachments[index].pixelFormat = format }
                if depth { d.depthAttachmentPixelFormat = .depth32Float }
                return try? device.makeRenderPipelineState(descriptor: d)
            }
            let state = MTLDepthStencilDescriptor()
            state.depthCompareFunction = .less
            state.isDepthWriteEnabled = true
            let array = MTLTextureDescriptor()
            array.textureType = .type2DArray
            array.pixelFormat = .rgba8Unorm
            array.width = 1024
            array.height = 1024
            array.arrayLength = 4
            array.mipmapLevelCount = 11
            array.usage = [.shaderRead, .renderTarget]
            let map = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .depth32Float, width: 2048, height: 2048, mipmapped: false)
            map.usage = [.shaderRead, .renderTarget]
            map.storageMode = .private
            guard let surface = pipeline("surface", [.rgba8Unorm, .rgba16Float], depth: true), let light = pipeline("light", [.rgba16Float], depth: false),
                  let finish = pipeline("finish", [.rgba8Unorm], depth: false), let depth = device.makeDepthStencilState(descriptor: state),
                  let maps = device.makeTexture(descriptor: array), let shadow = device.makeTexture(descriptor: map) else { return nil }
            self.surface = surface
            self.light = light
            self.finish = finish
            self.depth = depth
            self.maps = maps
            self.shadow = shadow
            var seed: UInt32 = 1
            var noise = [UInt8](repeating: 0, count: 1024 * 1024 * 4)
            for slice in 0..<4 {
                for index in noise.indices {
                    seed = seed &* 1_664_525 &+ 1_013_904_223
                    noise[index] = UInt8(truncatingIfNeeded: seed >> 24)
                }
                maps.replace(region: MTLRegionMake2D(0, 0, 1024, 1024), mipmapLevel: 0, slice: slice, withBytes: noise, bytesPerRow: 4096, bytesPerImage: 0)
            }
            guard let buffer = queue.makeCommandBuffer(), let blit = buffer.makeBlitCommandEncoder() else { return nil }
            blit.generateMipmaps(for: maps)
            blit.endEncoding()
            let clear = MTLRenderPassDescriptor()
            clear.depthAttachment.texture = shadow
            clear.depthAttachment.loadAction = .clear
            clear.depthAttachment.clearDepth = 0.7
            clear.depthAttachment.storeAction = .store
            buffer.makeRenderCommandEncoder(descriptor: clear)?.endEncoding()
            buffer.commit()
        }

        private func target(_ format: MTLPixelFormat, _ size: PixelSize, _ usage: MTLTextureUsage = [.shaderRead, .renderTarget]) -> MTLTexture? {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: size.width, height: size.height, mipmapped: false)
            d.usage = usage
            d.storageMode = .private
            return device.makeTexture(descriptor: d)
        }

        func measure(_ size: PixelSize, output: PixelSize, warmUp: Double, seconds: Double) -> (draw: Double, upscale: Double)? {
            guard let color = target(.rgba8Unorm, size), let normal = target(.rgba16Float, size), let z = target(.depth32Float, size),
                  let lit = target(.rgba16Float, size), let picture = target(.rgba8Unorm, size, [.shaderRead, .renderTarget]) else { return nil }
            var scaler: MTLFXSpatialScaler?
            if size != output {
                let d = MTLFXSpatialScalerDescriptor()
                d.inputWidth = size.width
                d.inputHeight = size.height
                d.outputWidth = output.width
                d.outputHeight = output.height
                d.colorTextureFormat = .rgba8Unorm
                d.outputTextureFormat = .rgba8Unorm
                d.colorProcessingMode = .perceptual
                guard let made = d.makeSpatialScaler(device: device), let upscaled = target(.rgba8Unorm, output, made.outputTextureUsage.union(.shaderRead)) else { return nil }
                made.colorTexture = picture
                made.outputTexture = upscaled
                scaler = made
            }
            func frame() -> (Double, Double)? {
                guard let buffer = queue.makeCommandBuffer() else { return nil }
                func pass(_ targets: [MTLTexture], _ pipeline: MTLRenderPipelineState, _ textures: [MTLTexture], instances: Int = 1) {
                    let d = MTLRenderPassDescriptor()
                    for (index, texture) in targets.enumerated() {
                        d.colorAttachments[index].texture = texture
                        d.colorAttachments[index].loadAction = .clear
                        d.colorAttachments[index].storeAction = .store
                    }
                    if instances > 1 {
                        d.depthAttachment.texture = z
                        d.depthAttachment.loadAction = .clear
                        d.depthAttachment.storeAction = .store
                    }
                    guard let encoder = buffer.makeRenderCommandEncoder(descriptor: d) else { return }
                    encoder.setRenderPipelineState(pipeline)
                    if instances > 1 { encoder.setDepthStencilState(depth) }
                    encoder.setFragmentTextures(textures, range: 0..<textures.count)
                    var lights = UInt32(MacLoad.lights)
                    encoder.setFragmentBytes(&lights, length: 4, index: 0)
                    encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3, instanceCount: instances)
                    encoder.endEncoding()
                }
                pass([color, normal], surface, [maps], instances: MacLoad.layers)
                pass([lit], light, [color, normal, shadow])
                pass([picture], finish, [lit])
                buffer.commit()
                var upscale = 0.0
                if let scaler, let second = queue.makeCommandBuffer() {
                    scaler.encode(commandBuffer: second)
                    second.commit()
                    second.waitUntilCompleted()
                    buffer.waitUntilCompleted()
                    upscale = max(second.gpuEndTime - max(second.gpuStartTime, buffer.gpuEndTime), 0) * 1000
                }
                buffer.waitUntilCompleted()
                return buffer.status == .completed ? ((buffer.gpuEndTime - buffer.gpuStartTime) * 1000, upscale) : nil
            }
            let start = Date()
            while Date().timeIntervalSince(start) < warmUp { guard frame() != nil else { return nil } }
            var draw: [Double] = [], upscale: [Double] = []
            let counted = Date()
            while Date().timeIntervalSince(counted) < seconds || draw.count < 20 {
                guard let (a, b) = frame() else { return nil }
                draw.append(a)
                upscale.append(b)
            }
            return (draw.sorted()[draw.count / 2], upscale.sorted()[upscale.count / 2])
        }
    }

    public static func calibrate(screen: GameScreen, games: [RenderScale], before: MetalFXUpscaling.Setting, warmUp: Double = 1.5, seconds: Double = 1.5,
                                 progress: @Sendable (Int) -> Void) -> MetalFXUpscaling.MacCalibration? {
        guard let scene = Scene() else { return nil }
        var steps: [MetalFXUpscaling.MacCalibration.Step] = []
        for (index, scale) in screen.steps.enumerated() {
            progress(index + 1)
            let size = scale.size(of: screen.size)
            guard let time = scene.measure(size, output: screen.size, warmUp: warmUp, seconds: seconds) else { return nil }
            steps.append(.init(scale: scale, draw: time.draw, upscale: time.upscale))
        }
        let limit = MetalFXUpscaling.macFrameLimit(refreshRate: screen.refreshRate)
        return .init(date: Date(), gpu: scene.device.name, screen: screen, steps: steps, limit: limit,
                     chosen: MetalFXUpscaling.chooseForMac(steps, limit: limit, games: games), games: games.count, before: before)
    }
}
