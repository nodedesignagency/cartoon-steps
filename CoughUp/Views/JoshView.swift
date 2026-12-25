import ImageIO
import MetalKit
import SwiftUI

/// Josh, and what falls out of him.
struct JoshView: UIViewRepresentable {
    let frame: Frame
    let fit: Fit

    func makeCoordinator() -> Puppeteer? { Puppeteer(on: MTLCreateSystemDefaultDevice()) }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView()
        view.device = context.coordinator?.device
        view.delegate = context.coordinator
        view.colorPixelFormat = .bgra8Unorm
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        // It draws when SwiftUI hands it a new frame, and only then.
        view.isPaused = true
        view.enableSetNeedsDisplay = true
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator?.show(frame, fit)
        view.setNeedsDisplay()
    }
}

/// Draws a frame with Metal. What it does to each point is in Art.metal.
@MainActor
final class Puppeteer: NSObject, MTKViewDelegate {
    // These four are laid out as they are in Art.metal.
    private struct Bone { var root: SIMD4<Float>, home: SIMD4<Float> }
    private struct Bit { var place: SIMD4<Float>, shape: SIMD4<Float> }
    private struct Page {
        var origin: SIMD2<Float>, size: SIMD2<Float>, art: SIMD2<Float>
        var scale: Float, cover: Float, beat: Float, boil: Float, opacity: Float, spare: Float = 0
    }

    private struct Net { let points: MTLBuffer, triangles: MTLBuffer, count: Int }

    let device: MTLDevice
    private let queue: MTLCommandQueue
    private let netPipeline: MTLRenderPipelineState, bitPipeline: MTLRenderPipelineState
    private let legs: Net, top: Net
    private let art: [String: MTLTexture]

    private var frame = Frame()
    private var fit: Fit?

    /// Nothing, if there's no Metal here or something's missing from the app.
    init?(on device: MTLDevice?) {
        guard let device, let queue = device.makeCommandQueue(), let library = device.makeDefaultLibrary(),
              let nets = Self.nets(device), let art = Self.pictures(device, queue)
        else {
            assertionFailure("Josh can't be drawn on this device, or something's missing from the app")
            return nil
        }
        func pipeline(_ vertex: String) -> MTLRenderPipelineState? {
            let plan = MTLRenderPipelineDescriptor()
            plan.vertexFunction = library.makeFunction(name: vertex)
            plan.fragmentFunction = library.makeFunction(name: "artFragment")
            let colour = plan.colorAttachments[0]!
            colour.pixelFormat = .bgra8Unorm
            colour.isBlendingEnabled = true
            // The pictures' colours are already multiplied by their opacity.
            colour.sourceRGBBlendFactor = .one
            colour.sourceAlphaBlendFactor = .one
            colour.destinationRGBBlendFactor = .oneMinusSourceAlpha
            colour.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            return try? device.makeRenderPipelineState(descriptor: plan)
        }
        guard let netPipeline = pipeline("netVertex"), let bitPipeline = pipeline("bitVertex") else {
            assertionFailure("Art.metal didn't make a pipeline")
            return nil
        }
        self.device = device
        self.queue = queue
        self.netPipeline = netPipeline
        self.bitPipeline = bitPipeline
        self.art = art
        (legs, top) = nets
        super.init()
    }

    func show(_ frame: Frame, _ fit: Fit) {
        self.frame = frame
        self.fit = fit
    }

    // MARK: Drawing

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let fit, let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
              let buffer = queue.makeCommandBuffer(), let pen = buffer.makeRenderCommandEncoder(descriptor: pass)
        else { return }
        if frame.presence > 0, !frame.joints.isEmpty {
            for piece in frame.pockets { draw(piece, with: pen, fit) }
            draw(legs, frame.isPizzaIn ? "legs-full" : "legs-empty", with: pen, fit)
            draw(top, "top-\(frame.face.rawValue)", with: pen, fit)
            for piece in frame.pieces { draw(piece, with: pen, fit) }
        }
        pen.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }

    private func draw(_ net: Net, _ name: String, with pen: MTLRenderCommandEncoder, _ fit: Fit) {
        guard let picture = art[name] else { return }
        let turned = zip(bones, frame.joints).map { bone, joint in
            Bone(root: SIMD4(Float(joint.root.x), Float(joint.root.y), Float(joint.turn), Float(joint.stretch)),
                 home: SIMD4(Float(bone.from.x), Float(bone.from.y), Float(bone.along.x), Float(bone.along.y)))
        }
        pen.setRenderPipelineState(netPipeline)
        pen.setVertexBuffer(net.points, offset: 0, index: 0)
        pen.setVertexBytes(turned, length: MemoryLayout<Bone>.stride * turned.count, index: 1)
        set(page(picture, fit, boil: 2.6, opacity: 1), picture, on: pen)
        pen.drawIndexedPrimitives(type: .triangle, indexCount: net.count, indexType: .uint16, indexBuffer: net.triangles, indexBufferOffset: 0)
    }

    private func draw(_ piece: Frame.Piece, with pen: MTLRenderCommandEncoder, _ fit: Fit) {
        let (name, foot): (String, Double) = switch piece.kind {
        case .ticket: ("ticket", 7)
        case .pizza: ("pizza", 18)
        case .taxi: ("taxi", 13)
        case .coinA: ("coin-a", 0)
        case .coinB: ("coin-b", 0)
        }
        guard let picture = art[name] else { return }
        // How many points one of the picture's pixels is. The taxi's is drawn finer.
        let size = piece.kind == .taxi ? 0.183 : 0.2745
        var bit = Bit(
            place: SIMD4(Float(piece.place.x), Float(piece.place.y), Float(piece.turn), Float(piece.squash)),
            shape: SIMD4(Float(Double(picture.width) * size), Float(Double(picture.height) * size), Float(foot), 0))
        pen.setRenderPipelineState(bitPipeline)
        pen.setVertexBytes(&bit, length: MemoryLayout<Bit>.stride, index: 0)
        set(page(picture, fit, boil: piece.kind == .taxi ? 3 : 2, opacity: piece.opacity), picture, on: pen)
        pen.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }

    private func page(_ picture: MTLTexture, _ fit: Fit, boil: Float, opacity: Double) -> Page {
        Page(origin: SIMD2(Float(fit.x), Float(fit.y)), size: SIMD2(Float(fit.size.width), Float(fit.size.height)),
             art: SIMD2(Float(picture.width), Float(picture.height)), scale: Float(fit.scale), cover: Float(fit.cover),
             beat: Float(Int(frame.time * 8) % 97), boil: boil, opacity: Float(opacity))
    }

    private func set(_ page: Page, _ picture: MTLTexture, on pen: MTLRenderCommandEncoder) {
        var page = page
        pen.setVertexBytes(&page, length: MemoryLayout<Page>.stride, index: 2)
        pen.setFragmentBytes(&page, length: MemoryLayout<Page>.stride, index: 2)
        pen.setFragmentTexture(picture, index: 0)
    }

    // MARK: What it's drawn from

    /// josh.net, which tools/art/export.py writes: for his legs, then for the rest of him, how many points and
    /// corners there are, the points, twelve numbers each, and the corners.
    private static func nets(_ device: MTLDevice) -> (Net, Net)? {
        guard let url = Bundle.main.url(forResource: "josh", withExtension: "net"), let data = try? Data(contentsOf: url) else { return nil }
        return data.withUnsafeBytes { raw -> (Net, Net)? in
            var place = 0
            func net() -> Net? {
                guard place + 8 <= raw.count, let start = raw.baseAddress else { return nil }
                let points = Int(raw.loadUnaligned(fromByteOffset: place, as: UInt32.self)) * 48
                let corners = Int(raw.loadUnaligned(fromByteOffset: place + 4, as: UInt32.self))
                let from = place + 8
                guard points > 0, corners > 0, from + points + corners * 2 <= raw.count,
                      let pointBuffer = device.makeBuffer(bytes: start + from, length: points, options: .storageModeShared),
                      let cornerBuffer = device.makeBuffer(bytes: start + from + points, length: corners * 2, options: .storageModeShared)
                else { return nil }
                place = (from + points + corners * 2 + 3) / 4 * 4
                return Net(points: pointBuffer, triangles: cornerBuffer, count: corners)
            }
            guard let legs = net(), let top = net() else { return nil }
            return (legs, top)
        }
    }

    private static func pictures(_ device: MTLDevice, _ queue: MTLCommandQueue) -> [String: MTLTexture]? {
        let names = ["legs-full", "legs-empty", "top-calm", "top-shock", "top-blink", "ticket", "pizza", "taxi", "coin-a", "coin-b"]
        guard let buffer = queue.makeCommandBuffer(), let shrink = buffer.makeBlitCommandEncoder() else { return nil }
        var art: [String: MTLTexture] = [:]
        for name in names {
            guard let texture = picture(name, device) else { return nil }
            shrink.generateMipmaps(for: texture)
            art[name] = texture
        }
        shrink.endEncoding()
        buffer.commit()
        return art
    }

    private static func picture(_ name: String, _ device: MTLDevice) -> MTLTexture? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let space = CGColorSpace(name: CGColorSpace.sRGB)
        else { return nil }
        let width = image.width, height = image.height
        // Blue first, opacity last, and the colours multiplied by it: what .bgra8Unorm holds.
        let order = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space, bitmapInfo: order) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let plan = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: true)
        plan.usage = .shaderRead
        guard let bytes = context.data, let texture = device.makeTexture(descriptor: plan) else { return nil }
        texture.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: bytes, bytesPerRow: context.bytesPerRow)
        return texture
    }
}
