import AppKit
import JavaScriptCore
import Metal

let family_softpocketpets:[Pal] = ["biscuit","puddle"].map { id in
    Pal(id:id,name:id.capitalized,family:"Little Friends",stage:1,
        color:id=="puddle" ? "FFD14A":"E6A253",power:"") { p,a in
        autoreleasepool {
            var pose = a
            pose.carry?.orient(a.dx,a.dy,depth:id=="puddle" ? 7:11,height:id=="puddle" ? 16:23)
            PocketStage.shared.draw(id,p,pose)
        }
    }
}

// JavaScriptCore runs the original Tagalong rig offline. Metal draws into
// a transparent texture so the desktop, picker and verification tools all
// share a single implementation and the same logical 160-unit viewport.
private final class PocketStage {
    static let shared = PocketStage()
    private let device:MTLDevice, queue:MTLCommandQueue, body:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    private let blur,melt,resolve:MTLComputePipelineState
    private let js = JSContext()!
    private let lock = NSLock()
    private struct Mesh {
        let vertices,indices:MTLBuffer
    }
    private var models = [String:Mesh]()
    private var buffers:Targets?
    private let colorSpace = CGColorSpaceCreateDeviceRGB()
    private var poseBuffer:MTLBuffer?
    private struct Targets {
        let aa,z,coat,first,second,joined,frame:MTLTexture
        init(_ device:MTLDevice,_ n:Int) {
            func texture(_ format:MTLPixelFormat,_ size:Int,_ ms:Bool = false,_ output:Bool = false)->MTLTexture {
                let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:size,height:size,mipmapped:false)
                desc.storageMode = output ? .shared:.private
                desc.usage = ms ? .renderTarget : format == .rgba16Float ? [.shaderRead,.shaderWrite] : output ? .shaderWrite:[.renderTarget,.shaderRead]
                if ms { desc.textureType = .type2DMultisample; desc.sampleCount = 4 }
                return device.makeTexture(descriptor:desc)!
            }
            aa = texture(.rgba8Unorm,n,true)
            z = texture(.depth32Float,n,true)
            coat = texture(.rgba8Unorm,n)
            first = texture(.rgba16Float,n/2)
            second = texture(.rgba16Float,n/2)
            joined = texture(.rgba16Float,n)
            frame = texture(.rgba8Unorm,n/2,false,true)
        }
    }
    private init() {
        func source(_ path:String)->String {
            let local = URL(fileURLWithPath:"Resources/"+path)
            let url = Bundle.main.url(forResource:path,withExtension:nil) ?? local
            return try! String(contentsOf:url,encoding:.utf8)
        }
        js.exceptionHandler = { _,error in NSLog("Pocket rig error %@",error?.toString() ?? "unknown") }
        js.evaluateScript(source("Pocket.js"))
        let gpu = MTLCreateSystemDefaultDevice()!
        device = gpu
        queue = gpu.makeCommandQueue()!
        let lib = try! gpu.makeLibrary(source:source("Pocket.metal"),options:nil)
        let d = MTLRenderPipelineDescriptor()
        d.vertexFunction = lib.makeFunction(name:"body")
        d.fragmentFunction = lib.makeFunction(name:"coat")
        d.colorAttachments[0].pixelFormat = .rgba8Unorm
        d.depthAttachmentPixelFormat = .depth32Float
        d.rasterSampleCount = 4
        body = try! gpu.makeRenderPipelineState(descriptor:d)
        let z = MTLDepthStencilDescriptor()
        z.isDepthWriteEnabled = true
        z.depthCompareFunction = .lessEqual
        depth = gpu.makeDepthStencilState(descriptor:z)!
        blur = try! gpu.makeComputePipelineState(function:lib.makeFunction(name:"blur")!)
        resolve = try! gpu.makeComputePipelineState(function:lib.makeFunction(name:"resolveFrame")!)
        melt = try! gpu.makeComputePipelineState(function:lib.makeFunction(name:"melt")!)
    }
    // Copy immediately. JavaScriptCore only guarantees the backing store
    // remains valid up to the next call into the JS runtime.
    private func buffer(_ v:JSValue,reusing storage:MTLBuffer? = nil)->MTLBuffer {
        let ctx = js.jsGlobalContextRef!
        let ref = v.jsValueRef!
        let count = JSObjectGetTypedArrayByteLength(ctx,ref,nil)
        let ptr = JSObjectGetTypedArrayBytesPtr(ctx,ref,nil)!
        if let storage, storage.length >= count {
            storage.contents().copyMemory(from:ptr,byteCount:count)
            return storage
        }
        return device.makeBuffer(bytes:ptr,length:count,options:.storageModeShared)!
    }
    func draw(_ id:String,_ p:Pen,_ a:Pose) {
        lock.lock()
        defer { lock.unlock() }
        let rig = js.objectForKeyedSubscript("Pocket")!
        if models[id] == nil {
            let data = rig.invokeMethod("build",withArguments:[id])!
            models[id] = Mesh(vertices:buffer(data.atIndex(0)),indices:buffer(data.atIndex(1)))
        }
        let mesh = models[id]!
        let tr = a.travel ?? .preview(a)
        let contact = a.typing?.pad(1) ?? a.reach
        let other = a.typing?.pad(-1)
        let side = contact?.side ?? a.carry?.side ?? 1
        let grip = a.carry?.grip ?? (0,0)
        let floor = FloorRoll(a)
        let spin = a.action == .dizzy ? Topple(a.u).turn:0
        let axial = pow(max(0,(abs(a.dy)-0.70)/0.30),2)
        let strike = (1.2+axial*0.26)*tr.impact-1.7*tr.anticipation
        let args:[Any] = [id,a.action.rawValue,a.u,a.t,a.time,atan2(a.dx,a.dy)+spin,a.travel != nil,
                          a.push.x,a.push.y,side,contact?.x ?? 0,(contact?.y ?? 0)+strike,
                          contact?.amount ?? 0,tr.padPressure,other?.x ?? grip.0,other?.y ?? grip.1,other?.amount ?? a.carry?.lift ?? 0,a.delight>0.6,
                          floor.axis,floor.angle,floor.tuck,floor.drift,floor.squash,
                          tr.cycle,tr.weight,a.speed,tr.groundCycle,tr.fast,tr.crossStep,a.gaze.x,a.gaze.y,tr.rest]
        // Draw holds the lock until GPU completion, so only the pose buffer
        // can be overwritten here. The cached mesh buffers stay immutable.
        let parts = buffer(rig.invokeMethod("pose",withArguments:args),reusing:poseBuffer)
        poseBuffer = parts
        var carry = a.carry
        if carry != nil, let grip = rig.invokeMethod("grip",withArguments:[id]), grip.isArray {
            carry?.attach(grip.atIndex(0).toDouble(),grip.atIndex(1).toDouble())
        }
        let transform = p.c.ctm
        let n = min(640,max(96,Int((hypot(transform.a,transform.b)*160).rounded())))
        if buffers?.frame.width != n { buffers = Targets(device,n*2) }
        let b = buffers!, cmd = queue.makeCommandBuffer()!
        let pass = MTLRenderPassDescriptor()
        let color = pass.colorAttachments[0]!
        color.texture = b.aa
        color.resolveTexture = b.coat
        color.clearColor = MTLClearColorMake(0,0,0,0)
        color.loadAction = .clear
        color.storeAction = .multisampleResolve
        pass.depthAttachment.texture = b.z
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.storeAction = .dontCare
        let draw = cmd.makeRenderCommandEncoder(descriptor:pass)!
        draw.setRenderPipelineState(body)
        draw.setDepthStencilState(depth)
        draw.setVertexBuffer(mesh.vertices,offset:0,index:0)
        draw.setVertexBuffer(parts,offset:0,index:1)
        draw.drawIndexedPrimitives(type:.triangle,indexCount:mesh.indices.length/4,indexType:.uint32,indexBuffer:mesh.indices,indexBufferOffset:0)
        draw.endEncoding()
        let step:Float = 0.0052*0.75
        func run(_ shader:MTLComputePipelineState,_ textures:[MTLTexture],_ axis:SIMD2<Float>) {
            var dir = axis
            let encoder = cmd.makeComputeCommandEncoder()!
            encoder.setComputePipelineState(shader)
            for (i,t) in textures.enumerated() { encoder.setTexture(t,index:i) }
            encoder.setBytes(&dir,length:8,index:0)
            let size = textures.last!.width
            encoder.dispatchThreads(MTLSize(width:size,height:size,depth:1),threadsPerThreadgroup:MTLSize(width:16,height:8,depth:1))
            encoder.endEncoding()
        }
        run(blur,[b.coat,b.first],SIMD2(step,0))
        run(blur,[b.first,b.second],SIMD2(0,step))
        run(melt,[b.coat,b.second,b.joined],.zero)
        run(resolve,[b.joined,b.frame],.zero)
        cmd.commit()
        cmd.waitUntilCompleted()
        var pixels = Data(count:n*n*4)
        pixels.withUnsafeMutableBytes {
            b.frame.getBytes($0.baseAddress!,bytesPerRow:4*n,from:MTLRegionMake2D(0,0,n,n),mipmapLevel:0)
        }
        let image = CGImage(width:n,height:n,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:4*n,
            space:colorSpace,bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedLast.rawValue),
            provider:CGDataProvider(data:pixels as CFData)!,decode:nil,shouldInterpolate:true,intent:.defaultIntent)!
        p.group(0,0,0,1,-1) {
            p.c.interpolationQuality = .low
            p.c.draw(image,in:CGRect(x:-80,y:-80,width:160,height:160))
        }
        carry?.draw(p,coat:id=="puddle" ? "F5B52E":"F3B9A0")
    }
}
