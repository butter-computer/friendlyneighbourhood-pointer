import AppKit

// The same desktop motion, anchor, reach and drawing code with a scripted
// pointer and fictional workspaces. No screen capture or live user data.
let scene=Int(CommandLine.arguments[1])!
let movie=CommandLine.arguments.contains("--movie")
let name=["black-cat","gastly","puddle","eevee"][scene]
let actor=catalog.first { $0.id == ["soot","dex-092","puddle","dex-133"][scene] }!
let frames=[570,450,450,720][scene]
let desktop=CGRect(x:0,y:0,width:width,height:height)
let m=Motion()
var ground=GroundTrack()
var tracking=PointerTracking(),phase=0.0, love=false, grip=false, fast=false
let art = (0..<4).map(landscape)
let wallpaper = workspace(scene,art)
var camera = Camera()
let windowScale=0.77
let c=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
c.translateBy(x:0,y:Double(height));c.scaleBy(x:1,y:-1)
NSGraphicsContext.current=NSGraphicsContext(cgContext:c,flipped:true)
let p=Pen(c)
func path(_ t:Double)->CGPoint {
    func move(_ start:Pt,_ end:Pt,_ at:Double,_ span:Double,_ bend:Pt=(0,0))->Pt {
        let u=ramp(t,at,span), arc=sin(Double.pi*u)
        return (start.0+(end.0-start.0)*u+bend.0*arc,start.1+(end.1-start.1)*u+bend.1*arc)
    }
    let point:Pt
    switch scene {
    case 0:
        let origin:Pt=(753,361),file:Pt=(466,448),folder:Pt=(974,450)
        if t<3.2 {
            let u=max(0,min(1,(t-0.36)/2.11))
            let a=4*Double.pi*(u-sin(2*Double.pi*u)*0.055)
            point=(origin.0+198*sin(a),origin.1+123*(1-cos(a)))
        } else if t<4.7 {point=move(origin,file,3.2,0.75,(-25,-42))}
        else if t<7.3 {
            let u=ramp(t,4.76,2.09)
            point=(file.0+508*u,448-109*sin(u*Double.pi)+54*sin(u*Double.pi*2)+2*u)
        } else {point=move(folder,(803,579),8.14,0.88,(61,19))}
    case 1:
        let nodes:[Pt]=[(436,492),(1075,389),(1075,463),(1075,537),(1075,611),(821,602)]
        var at=nodes[0]
        for i in 0...4 {
            let start=[0.12,1.68,3.33,4.98,6.62][i]
            if t>=start {
                let arc:Pt=[(0,-121),(-228,18),(-148,-28),(-261,27),(0,60)][i]
                at=move(nodes[i],nodes[i+1],start,[0.82,1.03,1.08,1,0.74][i],arc)
            }
        }
        point=at
    case 2:
        let next:Pt=(997,557)
        if t<1.2 {point=move((569,436),(882,557),0.13,0.61,(50,-88))}
        else if t<2.63 {point=move((882,557),next,1.22,0.83,(-13,-125))}
        else if t<5.1 {
            let u=ramp(t,2.63,2.45)
            point=(731+266*cos(2*Double.pi*u),557+106*sin(4*Double.pi*u)-165*sin(Double.pi*u))
        } else {point=move(next,(689,499),5.65,0.76,(36,-57))}
    default:
        // Cruise across open desktop, cut behind the window title, then slow
        // to a stop over the guide before scrolling in each direction.
        if t<2.35 {
            let u=ramp(t,0.26,1.92)
            point=(56+1280*u,733-155*sin(2*Double.pi*u)-520*u)
        } else if t<5.3 {
            point=move((1336,213),(953,469),2.35,1.03,(-23,-28))
        } else if t<7.67 {
            point=move((953,469),(879,573),5.3,0.92,(45,34))
        } else if t<8.88 {
            point=move((879,573),(1114,565),7.67,0.71,(13,-52))
        } else if t<10.55 {
            point=move((1114,565),(235,629),8.88,1.49,(0,183))
        } else {
            point=move((235,629),(441,698),10.55,1.15,(0,-50))
        }
    }
    return CGPoint(x:720+(point.0-720)*windowScale,y:450-(point.1-450)*windowScale)
}
let clicks=[[4.09,4.70,8.03],presses,[0.88,2.22,5.33],[8.48]][scene].map{Int(($0*60).rounded())}
var hits=0, downRolls=0, upRolls=0, walking=0
for frame in 0..<frames {
    autoreleasepool {
        let t=Double(frame)/60, pos=path(t)
        let scale=[1.05,1.01,1.28,1.16][scene]
        let (x,y,zoom)=camera.step(scene,t,pos,seconds:Double(frames)/60)
        let down=clicks.contains(frame)
        if down {m.down(0,pos,t)}
        if scene==2 && frame==391 {m.scroll(24,t)}
        if scene==3 {
            if (213...298).contains(frame) {m.scroll(-20,t)}
            if (385...433).contains(frame) {m.scroll(20,t)}
        }
        let dragging=scene==0 && t>=4.70 && t<6.96
        let held=dragging || clicks.contains{frame >= $0 && frame < $0+6}
        let hover=clicks.contains{frame >= $0-7 && frame <= $0+10}
        let shown=tracking.update(pos,t)
        var pose=m.frame(t,pos,held:held,focus:hover || phase>0.05,item:dragging && t>=4.80 ? .file:nil)
        let anchor=PointerAnchor(shown,desktop,scale,pal:actor,movement:tracking.movement,pose:pose)
        ground.apply(&pose,anchor,scale:scale,pal:actor)
        let tapping=[Action.left,.drag,.hold].contains(pose.action)
        let playing=pose.action == .scroll
        phase=min(1,max(0,phase+(tapping ? 15:hover ? 7.8:playing ? -14:-6.6)/60))
        if phase>0 {pose.reach=anchor.contact(pos,scale:scale,amount:phase*phase*(3-2*phase))}
        if playing && scene==3 {
            if frame<370 {downRolls+=1} else {upRolls+=1}
        }
        if pose.action == .walk {walking+=1}
        if pose.love != nil {love=true}
        if pose.carry?.lift == 1 {grip=true}
        if pose.action == .run {fast=true}
        if pose.travel!.impact>0.5 && phase==1 {hits+=1}
        let sample=[[10,58,103,176,253,329,402,454,520],[15,83,132,186,285,378],[17,62,155,219,280,326,409],[8,72,145,205,230,266,330,397,446,514,604,686]][scene].contains(frame)
        if !movie && !sample {return}
        p.group(x,y,0,zoom,zoom) {
            p.group(-720,-450) {
                p.photo(wallpaper,0,0,1440,900)
                p.group(720,450,0,windowScale,windowScale) {
                    p.group(-720,-450) {
                        switch scene {
                        case 0: files(p,t,art)
                        case 1: night(p,t)
                        case 2: radio(p,t,art)
                        default: trailGuide(p,t,art)
                        }
                    }
                }
                let k=160*scale
                let bounds=CGRect(x:anchor.center.x-k/2,y:900-anchor.center.y-k/2,width:k,height:k)
                Overlay.paint(p,bounds,actor,pose,anchor.tilt,dot:CGPoint(x:pos.x,y:900-pos.y))
            }
        }
        if sample {writePNG(c.makeImage()!,".build/showcase/\(name)-\(frame).png")}
        if movie {FileHandle.standardOutput.write(Data(bytesNoCopy:c.data!,count:width*height*4,deallocator:.none))}
    }
}
FileHandle.standardError.write(Data("\(name) \(frames) frames, fast=\(fast), love=\(love), file=\(grip), contact frames=\(hits), walking=\(walking), down/up roll frames=\(downRolls)/\(upRolls)\n".utf8))
precondition(fast && hits>0 && (scene != 0 || (love && grip)))
precondition(scene != 3 || (downRolls>90 && upRolls>55 && walking>30))
