import AppKit

let cat = catalog.first { $0.id=="soot" }!
func paint(_ p:Pen,_ pal:Pal,_ x:Double,_ y:Double,_ size:Double,_ u:Double,_ yaw:Double,_ t:Double) {
    let phase = u-floor(u)
    let a = Pose(action:.scroll,time:t,t:t,u:phase,dx:sin(yaw),dy:cos(yaw),speed:0)
    p.group(x,y,0,size,size) { pal.draw(p,a) }
}
func sheet(_ pals:[Pal],_ name:String,_ columns:Int,_ size:Int) {
    writePNG(bitmap(columns*size,pals.count*size) { p in
        for (j,pal) in pals.enumerated() {
            for i in 0..<columns {
                let x = i*size, y = j*size, unit = Double(size)/112
                p.c.setFillColor(p.color((i+j)%2==0 ? "F2F1F7":"F8F7F5"))
                p.c.fill(CGRect(x:x,y:y,width:size,height:size))
                let u = Double(i)/Double(columns)
                let sign = name=="Roll" && j==1 ? -1.0:1.0
                paint(p,pal,Double(x)+56*unit,Double(y)+62*unit,unit,sign*u,0.52,u*0.58)
            }
        }
    },"Previews/"+name+".png")
}
sheet([cat,cat],"Roll",8,184)
sheet(catalog,"Roll-All",12,120)
if !CommandLine.arguments.contains("--video") { exit(0) }
let w=1200,h=560
let c = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
c.translateBy(x:0,y:CGFloat(h)); c.scaleBy(x:1,y:-1)
let p = Pen(c)
for frame in 0..<420 {
    autoreleasepool {
        let t=Double(frame)/60
        for col in 0...1 {
            let x=col*600
            p.c.setFillColor(p.color(col==0 ? "EFEDF6":"F7F5F1"))
            p.c.fill(CGRect(x:x,y:0,width:600,height:h))
            let label = col==0 ? "↑   Scroll up     ·     Clockwise":"↓   Scroll down     ·     Counterclockwise"
            let line = NSAttributedString(string:label,attributes:[.font:NSFont.systemFont(ofSize:22,weight:.semibold),.foregroundColor:NSColor(calibratedRed:0.26,green:0.24,blue:0.34,alpha:1)])
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext:c,flipped:true)
            line.draw(at:CGPoint(x:Double(x+300)-line.size().width/2,y:33))
            NSGraphicsContext.restoreGraphicsState()
            let pal = frame<210 ? cat : catalog.first { $0.id == (col==0 ? "biscuit":"puddle") }!
            let size=frame<210 ? 4.9:5.8
            let time=Double(frame%210)/60
            let u = time<1.85 ? min(2,max(0,(time-0.26)/Action.scroll.duration)) : min(1,(time-1.85)/1.32)
            paint(p,pal,Double(x+300),315,size,col==0 ? u:-u,0.52,t)
        }
        FileHandle.standardOutput.write(Data(bytesNoCopy:c.data!,count:w*h*4,deallocator:.none))
    }
}
