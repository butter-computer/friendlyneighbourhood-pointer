import AppKit
import ImageIO
import UniformTypeIdentifiers

func bitmap(_ width:Int,_ height:Int, _ content:(Pen)->Void) -> CGImage {
    let c = CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,
                      space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x:0,y:Double(height)); c.scaleBy(x:1,y:-1)
    content(Pen(c))
    return c.makeImage()!
}
func writePNG(_ image:CGImage, _ path:String) {
    let dst = CGImageDestinationCreateWithURL(URL(fileURLWithPath:path) as CFURL,UTType.png.identifier as CFString,1,nil)!
    CGImageDestinationAddImage(dst,image,nil)
    precondition(CGImageDestinationFinalize(dst))
}
func sheet(_ list:[Pal], _ actions:[Action], _ path:String, columns:Int = 6, scale:Int = 160) {
    let n = list.count*actions.count
    writePNG(bitmap(columns*scale,((n+columns-1)/columns)*scale) { p in
        for j in 0..<n {
            let row = j/columns, col = j%columns, k = Double(scale)
            let bg = (row+col)%2==0 ? "F6F5F3":"E8E8EE"
            p.c.setFillColor(p.color(bg))
            p.c.fill(CGRect(x:col*scale,y:row*scale,width:scale,height:scale))
            let a = actions[j%actions.count]
            p.group((Double(col)+0.5)*k,(Double(row)+0.5)*k,0,k/135,k/135) {
                list[j/actions.count].draw(p,.sample(a,a == .scroll ? 0.34 : 0.46,angle:a == .run ? 1.35:0.54))
            }
        }
    },path)
}
func renderFrames(_ folder:String) {
    var travel = Travel()
    for frame in 0..<300 {
        autoreleasepool {
            let t = Double(frame)/30
            func ease(_ start:Double,_ span:Double) -> Double {
                let u = max(0,min(1,(t-start)/span))
                return u*u*(3-2*u)
            }
            let speed = (285*ease(0.5,0.7)+740*ease(2.6,1.2))*(1-ease(6.5,0.8))
            let angle = 0.47+1.10*ease(0.5,1.0)-3.14*ease(4.7,1.3)+2.04*ease(6.7,0.9)
            let stretch = t>=7.8 && t<9.22
            let action:Action = stretch ? .stretch:speed>650 ? .run:speed>10 ? .walk:.idle
            travel.advance(dt:1/30,speed:speed,turn:0,moving:speed>10,active:action)
            let elapsed = stretch ? t-7.8:t
            let u = (elapsed/action.duration).truncatingRemainder(dividingBy:1)
            let pose = Pose(action:action,time:t,t:elapsed,u:u,dx:sin(angle),dy:cos(angle),speed:speed/1100,travel:travel)
            let image = bitmap(2100,560) { p in
                for (i,pal) in catalog.enumerated() {
                    let x = (i%7)*300, y = (i/7)*280
                    p.c.setFillColor(p.color(i%2==0 ? "F6F5F3":"E8E8EE"))
                    p.c.fill(CGRect(x:x,y:y,width:300,height:280))
                    p.group(Double(x+150)+sin(angle)*14,Double(y+164),0,2.02,2.02) { pal.draw(p,pose) }
                }
            }
            writePNG(image,folder+String(format:"/%04d.png",frame))
        }
    }
}

func gaitSheet(_ pal:Pal,_ path:String) {
    writePNG(bitmap(1200,600) { p in
        for i in 0..<16 {
            let x = i%4*300, y = i/4*150
            p.c.setFillColor(p.color(i%2 == 0 ? "F4F3F1":"EBEBED"))
            p.c.fill(CGRect(x:x,y:y,width:300,height:150))
            var pose = Pose.sample(i<8 ? .walk:.run,Double(i%8)/8,angle:1.26)
            for j in 0..<2 {
                pose.bones = j == 1
                p.group(Double(x+82+150*j),Double(y+80),0,1.02,1.02) { pal.draw(p,pose) }
            }
        }
    },path)
}
