import AppKit

let all = CommandLine.arguments.contains("--all"), movie = CommandLine.arguments.contains("--movie")
let w = all ? 1792:1440, h = all ? 664:1020
let c = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
c.translateBy(x:0,y:Double(h)); c.scaleBy(x:1,y:-1)
NSGraphicsContext.current=NSGraphicsContext(cgContext:c,flipped:true)
let p=Pen(c)
let cat = catalog.first { $0.id=="soot" }!
let grid:[(String,Action,Double)] = [
    ("Move",.run,0.24),("Left click",.left,0.32),("Right click",.right,0.46),("Middle click",.both,0.51),
    ("Drag yarn",.drag,0.4),("Loading",.loading,0.3),("Scroll",.scroll,0.43),("Volume",.volume,0.4),
    ("Gentle shake",.gentle,0.49),("Hard shake",.dizzy,0.74),("Rest",.sleep,0.3),("Wake up",.wake,0.48)]
let script:[(String,Action,Double)] = [
    ("Downward tap",.left,0),("Upward tap",.left,.pi),("Right click",.right,0.28),("Middle click",.both,0.28),
    ("Drag yarn",.drag,0.72),("Loading",.loading,0.28),("Volume",.volume,0.32),("Gentle shake",.gentle,0.48),
    ("Hard shake",.dizzy,0.36),("Rest",.sleep,0.22),("Wake up",.wake,0.24)]
func label(_ name:String,_ x:Double,_ y:Double) {
    let text=NSAttributedString(string:name,attributes:[.font:NSFont.systemFont(ofSize:all ? 21:25,weight:.semibold),.foregroundColor:NSColor(calibratedRed:0.17,green:0.14,blue:0.24,alpha:1)])
    text.draw(at:.init(x:x-text.size().width/2,y:y))
}
func draw(_ pal:Pal,_ name:String,_ action:Action,_ phase:Double,_ yaw:Double,_ time:Double,_ index:Int) {
    let columns=all ? 7:4, width=w/columns, height=all ? 300:340
    let x=index%columns*width, y=index/columns*height+(all ? 64:0)
    c.setFillColor(p.color((index%columns+index/columns)%2==0 ? "F0EFF6":"FDF9F3"))
    c.fill(.init(x:x,y:y,width:width,height:height))
    var a = Pose.sample(action,phase,angle:yaw)
    a = Pose(action:action,time:time,t:a.t,u:a.u,dx:a.dx,dy:a.dy,speed:a.speed)
    let pt=CGPoint(x:512,y:512)
    let anchor=PointerAnchor(pt,CGRect(x:0,y:0,width:1024,height:1024),1,pal:pal,pose:a)
    if [.left,.right,.both,.drag].contains(action) {
        let reach = action == .drag ? 1:min(1,phase*6,(1-phase)*5)
        a.reach=anchor.contact(pt,scale:1,amount:reach*reach*(3-2*reach))
        if action == .drag {
            a.carry=Carry(kind:.yarn,lift:1,sway:0.34*sin(a.phase),beat:sin(a.phase),side:1,rotation:a.phase)
        }
    }
    let zoom=all ? 1.81:2.48
    let middle=Double(x+width/2)
    p.group(middle,Double(y+height/2-7),0,zoom,zoom) { pal.draw(p,a) }
    label(name,middle,Double(y+height-53))
}
// Give every clip its own native timing, including the full recovery.
let lengths = script.map { max(60, Int(ceil($0.1.duration*60))) }
let total = lengths.reduce(0,+)
for frame in 0..<(movie ? (all ? total:456):1) {
    autoreleasepool {
        let t=Double(frame)/60
        if all {
            var index=0, local=frame
            while local>=lengths[index] { local -= lengths[index]; index += 1 }
            let (name,action,yaw)=script[index]
            c.setFillColor(p.color("FFFFFF"))
            c.fill(CGRect(x:0,y:0,width:w,height:64))
            label(name,Double(w)/2,18)
            let u=min(1,Double(local)/60/action.duration)
            for (i,pal) in catalog.enumerated() {
                draw(pal,pal.name,action,u,yaw,t,i)
            }
            if local == Int(0.7*60*action.duration) { writePNG(c.makeImage()!,".build/reactions/step-\(index).png") }
        } else {
            for (i,(name,action,still)) in grid.enumerated() {
                let cycle = action == .dizzy ? 1.9 : action.loops ? action.duration : 1.52
                let u = movie ? min(1,t.truncatingRemainder(dividingBy:cycle)/action.duration):still
                let yaw = action == .run ? 1.1 : action == .left ? (t<3.8 ? 0:Double.pi) : 0.38
                draw(cat,name,action,u,yaw,t+0.5,i)
            }
        }
        if movie {
            FileHandle.standardOutput.write(Data(bytesNoCopy:c.data!,count:w*h*4,deallocator:.none))
        } else { writePNG(c.makeImage()!,"Previews/Reactions.png") }
    }
}
