import AppKit

// The same pointer trace seen by every rig. Keep each body near its own
// frame center so changes in heading and the stride can be compared.
let w=1792, h=600
let ctx=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.translateBy(x:0,y:Double(h))
ctx.scaleBy(x:1,y:-1)
NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx,flipped:true)
let p=Pen(ctx), motion=Motion()
let screen=CGRect(x:0,y:0,width:1440,height:900)
var ground=catalog.map { _ in GroundTrack() }
var reach=0.0, seen=Set<Action>()
func ease(_ t:Double,_ from:Double,_ duration:Double)->Double {
    let x=max(0,min(1,(t-from)/duration))
    return x*x*(3-2*x)
}
for frame in 0..<600 {
    autoreleasepool {
        let t=Double(frame)/60
        let angle=2*Double.pi*ease(t,2.1,2.12)
        let dx=200*ease(t,0.38,1.72)+238*sin(angle)-403*ease(t,5.65,1.25)
        let dy=82*sin(3.14*ease(t,0.38,1.72))+172*(1-cos(angle))
        let point=CGPoint(x:638+dx,y:579-dy)
        if frame==333 {motion.down(0,point,t)}
        if frame==466 || frame==514 {motion.scroll(frame==466 ? 30:-30,t)}
        let held=(333..<424).contains(frame)
        let pose=motion.frame(t,point,held:held,focus:reach>0,item:held && frame>341 ? .file:nil)
        seen.insert(pose.action)
        reach=min(1,max(0,reach+(held ? 15:-6.6)/60))
        for (i,pal) in catalog.enumerated() {
            let x=i%7*256, y=i/7*300
            ctx.setFillColor(p.color(i%2==0 ? "F1EFF8":"FDF9F2"))
            ctx.fill(CGRect(x:x,y:y,width:256,height:300))
            var a=pose
            let anchor=PointerAnchor(point,screen,1,pal:pal,movement:a.travel!.weight,pose:a)
            ground[i].apply(&a,anchor,scale:1,pal:pal)
            a.reach=reach>0 ? anchor.contact(point,scale:1,amount:reach*reach*(3-2*reach)):nil
            let scale=pal.id=="dex-025" ? 1.59:1.68
            p.group(Double(x+128)+dx*0.031,Double(y+152)-dy*0.045,0,scale,scale){ pal.draw(p,a) }
            // A neighbour must never paint over the end of a moving tail.
            let rgba=ctx.data!.assumingMemoryBound(to:UInt32.self)
            let bg=rgba[(y+1)*w+x+1]
            for line in 0..<300 {
                let offset=(y+line)*w+x
                precondition(rgba[offset+2]==bg && rgba[offset+253]==bg,"Edge contact \(pal.id) frame \(frame)")
            }
            let label=NSAttributedString(string:pal.name,attributes:[.font:NSFont.systemFont(ofSize:19,weight:.semibold),.foregroundColor:NSColor(calibratedRed:0.19,green:0.16,blue:0.26,alpha:1)])
            label.draw(at:CGPoint(x:Double(x+128)-label.size().width/2,y:Double(y+251)))
        }
        if [18,188,382,478].contains(frame) {writePNG(ctx.makeImage()!,".build/showcase/overview-\(frame).png")}
        FileHandle.standardOutput.write(Data(bytesNoCopy:ctx.data!,count:w*h*4,deallocator:.none))
    }
}
precondition(seen.isSuperset(of:[.idle,.walk,.run,.drag,.release,.scroll]))
