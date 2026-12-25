import AppKit

let screen=CGRect(x:0,y:0,width:1400,height:800)
let point=CGPoint(x:720,y:360)
let modes:[Action] = [.idle,.walk,.run,.left,.hold,.drag,.drag,.release]
func sample(_ pal:Pal,_ mode:Int,_ angle:Double,_ pos:CGPoint = point,_ phase:Double = 0.41)->Pose {
    let action=modes[mode]
    var a=Pose.sample(action,phase,angle:angle)
    if (3...7).contains(mode) {
        let anchor=PointerAnchor(pos,screen,1,pal:pal,movement:mode>=5 ? 1:0,pose:a)
        let target=anchor.contact(pos,scale:1,amount:mode==7 ? 0.58:1)
        a.reach=target
        if mode==6 || mode==7 {
            a.carry=Carry(kind:.file,lift:mode==7 ? 0.53:1,sway:0.17,beat:0,side:target.side)
        }
    }
    return a
}
// Run actual motion and contact smoothing through pickup, full turns and release.
// Keep the camera centered on each pal so the grip can be inspected at speed.
func dragMovie() {
    let w = 1792, h = 512
    let c = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x:0,y:CGFloat(h)); c.scaleBy(x:1,y:-1)
    let pen = Pen(c), m = Motion()
    var tracking = PointerTracking(), phase = 0.0
    let pixels = c.data!.assumingMemoryBound(to:UInt8.self)
    for frame in 0..<480 {
        autoreleasepool {
            let t = Double(frame)/60
            let held = (18..<191).contains(frame) || (223..<438).contains(frame)
            let first = min(1,max(0,(t-0.35)/2.75))
            let second = min(1,max(0,(t-3.8)/3.45))
            let angle = (first - second)*2*Double.pi
            let pos = CGPoint(x:169+150*sin(angle),y:360+125*cos(angle))
            let shown = tracking.update(pos,t)
            let rest = PointerAnchor(shown,screen,1,pal:catalog[0]).restAngle
            if frame==18 || frame==223 {m.down(0,pos,t)}
            var a = m.frame(t,pos,held:held,restAngle:rest,focus:phase>0.05,item:held && frame>=226 ? .file:nil)
            phase = min(1,max(0,phase+(held ? 15:-6.6)/60))
            let reach = phase*phase*(3-2*phase)
            for (i,pal) in catalog.enumerated() {
                let x = (i%7)*256, y = (i/7)*256
                let tile = CGRect(x:x,y:y,width:256,height:256)
                c.clear(tile)
                let anchor = PointerAnchor(shown,screen,1,pal:pal,movement:tracking.movement,pose:a)
                a.reach = reach>0 ? anchor.contact(pos,scale:1,amount:reach):nil
                let scale = 2.05
                pen.group(Double(x+128),Double(y+147),anchor.tilt,scale,scale) {pal.draw(pen,a)}
                if let target = a.reach, reach==1 {
                    let ix = Int(128+scale*target.x)+x, iy = Int(147+scale*target.y)+y
                    precondition(pixels[4*(iy*w+ix)+3]>128,"Lost contact for \(pal.id) at frame \(frame)")
                    if let page = a.carry { precondition(page.side == target.side) }
                }
                c.setFillColor(pen.color(i%2==0 ? "EFEEF5":"FBF8F3"))
                c.setBlendMode(.destinationOver); c.fill(tile); c.setBlendMode(.normal)
            }
            if [107,285,329,395,441].contains(frame) {writePNG(c.makeImage()!,".build/drag-\(frame).png")}
            FileHandle.standardOutput.write(Data(bytesNoCopy:c.data!,count:w*h*4,deallocator:.none))
        }
    }
}
if CommandLine.arguments.contains("--movie") { dragMovie(); exit(0) }
let dir = CommandLine.arguments[1]
func grid(_ pals:[Pal],_ modes:[Int],_ name:String,columns:Int=12,size:Int=122,_ pos:CGPoint=point) {
    writePNG(bitmap(columns*size,pals.count*modes.count*size){p in
        for (row,pal) in pals.enumerated() {
            for (sub,mode) in modes.enumerated() {
                for i in 0..<columns {
                    let r = row*modes.count+sub
                    let x = i*size, y=r*size
                    p.c.setFillColor(p.color((i+r)%2==0 ? "F1F0F5":"FCFAF7"))
                    p.c.fill(CGRect(x:x,y:y,width:size,height:size))
                    let a=sample(pal,mode,Double(i)*2*Double.pi/Double(columns),pos)
                    let scale=Double(size)/126
                    p.group(Double(x)+Double(size)*0.5,Double(y)+Double(size)*0.58,0,scale,scale){pal.draw(p,a)}
                }
            }
        }
    },dir+"/"+name+".png")
}
grid(catalog,[5],"Dragging")
grid(catalog,[6],"Carrying")
grid(catalog,[3],"Tapping")
grid(catalog,[2],"Sprinting")
grid(catalog,[5],"Corner",columns:8,size:131,CGPoint(x:74,y:799))
grid([catalog[3]],[0,3,5,6,7],"Tongue",columns:10,size:152)
if CommandLine.arguments.count<3 {exit(0)}
let width=168
let c=CGContext(data:nil,width:width,height:width,bitsPerComponent:8,bytesPerRow:4*width,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
c.translateBy(x:84,y:84);c.scaleBy(x:1,y:-1)
let px=c.data!.assumingMemoryBound(to:UInt8.self)
let pen=Pen(c)
var issues=0,frames=0
for pal in catalog {
    for mode in modes.indices {
        var maxChange=0.0, worst=0, gaps=0, gapYaw=0, clipped=0, missed=0
        var previous = [UInt8](repeating:0,count:width*width*4)
        var mask = [Bool](repeating:false,count:width*width)
        var stack=[Int]()
        for deg in 0...360 {
            let a=sample(pal,mode,Double(deg)*Double.pi/180)
            c.clear(CGRect(x:-84,y:-84,width:168,height:168))
            pen.group {pal.draw(pen,a)}
            var delta=0,area=0
            for i in 0..<width*width {
                let j=i*4, alpha=px[j+3]
                mask[i]=alpha>36
                if alpha>36 {
                    if i%width<4 || i%width>=164 || i/width<4 || i/width>=164 {clipped+=1}
                    area+=1
                }
                if alpha>0 || previous[j+3]>0 {
                    for k in j...j+3 {delta += abs(Int(px[k])-Int(previous[k]));previous[k]=px[k]}
                }
            }
            if let r=a.reach, r.amount==1 {
                let j=4*(Int(r.y+84)*width+Int(r.x+84))
                if px[j+3]<128 {missed+=1}
            }
            let score=Double(delta)/Double(area*1020)
            if deg>0 && score>maxChange {maxChange=score;worst=deg}
            var main=0, stray=0
            for i in mask.indices where mask[i] {
                stack.append(i);mask[i]=false
                var n=0
                while let j=stack.popLast(){
                    n+=1
                    for k in [j+1,j-1,j-width,j+width,j-width-1,j-width+1,j+width-1,j+width+1] where k>=0 && k<mask.count && mask[k] {
                        mask[k]=false; stack.append(k)
                    }
                }
                if n>main {stray+=main; main=n} else {stray+=n}
            }
            if stray>gaps {gaps=stray;gapYaw=deg}
            frames+=1
        }
        print(pal.id,mode,String(format:"%0.4f",maxChange),worst,gaps,gapYaw,clipped,missed)
        fflush(stdout)
        if missed>0 || clipped>0 || gaps>0 {issues+=1}
    }
}
print("Frames",frames,"groups with gaps, clipping or missed contact",issues)
if issues>0 {exit(2)}
