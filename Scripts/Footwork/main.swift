import AppKit
let width=1792,height=654
let c=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
c.translateBy(x:0,y:Double(height)); c.scaleBy(x:1,y:-1)
NSGraphicsContext.current=NSGraphicsContext(cgContext:c,flipped:true)
let p=Pen(c)
func title(_ name:String,_ x:Double,_ y:Double,_ size:Double) {
    let a=NSAttributedString(string:name,attributes:[.font:NSFont.systemFont(ofSize:size,weight:.semibold),.foregroundColor:NSColor(calibratedRed:0.19,green:0.16,blue:0.26,alpha:1)])
    a.draw(at:.init(x:x-a.size().width/2,y:y))
}
let m=Motion()
var ground = catalog.map{_ in GroundTrack()},tracking=PointerTracking(), fit=MenuFit()
let screen=CGRect(x:0,y:0,width:6000,height:1200)
var pos=CGPoint(x:600,y:600)
var reach=0.0
func easePreview(_ v:Double)->Double { let x=max(0,min(1,v)); return x*x*(3-2*x) }
for frame in 0..<1020 {
    autoreleasepool {
        let t=Double(frame)/60
        let stroll = 57*easePreview((t-0.18)/0.55)
        let brisk = 95*easePreview((t-1.42)/0.83)
        let sprint = 139*easePreview((t-3.0)/0.52)
        var speed = (stroll+brisk+sprint)*(1-easePreview((t-4.6)/0.7))
        speed += (-73*easePreview((t-5.4)/0.48))*(1-easePreview((t-7)/0.32))
        speed += 105*easePreview((t-7.67)/0.46)*(1-easePreview((t-9.6)/0.4))
        pos.x+=speed/60
        if frame==456 {m.down(0,pos,t)}
        if frame==638 {m.down(0,pos,t)}
        let level = frame<742 ? 0.5625 : frame<790 ? 0:0.91
        m.systemEvent(t,busy:false,volume:[696,742,790].contains(frame),level:level)
        if frame==880 {m.trigger(.gentle,t)}
        let held=(456..<603).contains(frame)
        let menu=(622..<677).contains(frame)
        let size=fit.update(menu,t)
        let shown=tracking.update(pos,t)
        let pose=m.frame(t,pos,held:held,focus:menu,scale:size)
        let tapping=[Action.left,.drag,.hold].contains(pose.action)
        reach=min(1,max(0,reach+(tapping ? 15:menu ? 7.8:-6.6)/60))
        c.setFillColor(p.color("FFFFFF"))
        c.fill(CGRect(x:0,y:0,width:width,height:54))
        let name=t<1.62 ? "Walk":t<3.42 ? "Brisk walk":t<5.4 ? "Sprint and settle":t<7.6 ? "Turn":t<10.28 ? "Roll the yarn":t<11.55 ? "Menu hover and tap":t<12.36 ? "Volume · 56%":t<13.16 ? "Muted":t<14.66 ? "Volume · 91%":"Gentle shake"
        title(name,896,12,23)
        for (i,pal) in catalog.enumerated() {
            let x=i%7*256, y=54+i/7*300
            let mid=Double(x+128)
            var a=pose
            let anchor=PointerAnchor(shown,screen,size,pal:pal,movement:tracking.movement,pose:a)
            ground[i].apply(&a,anchor,scale:size,pal:pal)
            a.reach=reach>0 ? anchor.contact(pos,scale:size,amount:easePreview(reach)):nil
            p.group {
                let cell=CGRect(x:x,y:y,width:256,height:300)
                c.clip(to:cell)
                c.setFillColor(p.color(i%2==0 ? "F2F0F7":"FAF7EF"))
                c.fill(cell)
                let k=1.78
                let d=Double(y+145)
                p.group(mid,d,0,k,k) {
                    for j in -4...4 {
                        let s=Double(j)*24-anchor.center.x.truncatingRemainder(dividingBy:24)
                        p.line([(s,39),(s+6,39)],"C8C3CF",1.22)
                    }
                    let dot=CGPoint(x:pos.x-anchor.center.x,y:anchor.center.y-pos.y)
                    let r=80*size
                    Overlay.paint(p,CGRect(x:-r,y:-r,width:2*r,height:2*r),pal,a,anchor.tilt,dot:dot,clickFeedback:true)
                }
                title(pal.name,mid,Double(y+249),19)
            }
        }
        if [115,239,528,648,723,761,807,919].contains(frame) {writePNG(c.makeImage()!,".build/footwork/frame-\(frame).png")}
        FileHandle.standardOutput.write(Data(bytesNoCopy:c.data!,count:width*height*4,deallocator:.none))
    }
}
