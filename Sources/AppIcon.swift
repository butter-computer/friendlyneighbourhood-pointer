import AppKit

func icon(_ path:String) {
    writePNG(bitmap(1024,1024) { AppIcon.highFive.draw($0) },path)
}

enum AppIcon: CaseIterable {
    case companion, peek, dash, highFive

    private var mask:CGPath {
        let path = CGMutablePath()
        path.move(to:CGPoint(x:512,y:100))
        for i in 0..<4 {
            let turn = CGAffineTransform(translationX:512,y:512).rotated(by:CGFloat(i) * .pi/2)
            path.addLine(to:.init(x:112,y:-412),transform:turn)
            path.addCurve(to:.init(x:412,y:-112),control1:.init(x:359,y:-412),control2:.init(x:412,y:-359),transform:turn)
        }
        path.closeSubpath()
        return path
    }

    // The menu bar has only 19 points. Enlarge the pads and keep
    // the glass highlights inside the silhouette so they survive on light bars.
    static func menuImage() -> NSImage {
        let size = NSSize(width:19,height:19)
        let image = NSImage(size:size)
        let art = bitmap(304,304) { p in
            p.group(152,152,0,0.354,0.354) {
                p.group(-512,-512) { AppIcon.highFive.glassBadge(p) }
            }
        }
        for n in [19,38] {
            let rep = NSBitmapImageRep(cgImage:bitmap(n,n) { p in
                p.c.interpolationQuality = .high
                p.group(0,Double(n),0,1,-1) { p.c.draw(art,in:CGRect(x:0,y:0,width:n,height:n)) }
            })
            rep.size = size
            image.addRepresentation(rep)
        }
        image.isTemplate = false
        image.accessibilityDescription = "Pointer Pals"
        return image
    }

    private func glassBadge(_ p:Pen) {
        let c = p.c, kitten = family_softcats[0]
        let glass = CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB)!,
            colors:["FFF5C2DB","FFB754E9","FB765FF5"].map { p.color($0) } as CFArray,locations:nil)!
        c.addPath(mask)
        c.clip()
        c.drawLinearGradient(glass,start:.init(x:430,y:100),end:.init(x:570,y:924),
                             options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        p.group {
            c.setShadow(offset:.init(width:0,height:-12*abs(c.ctm.a)),blur:22*abs(c.ctm.a),color:p.color("48172E75"))
            c.beginTransparencyLayer(auxiliaryInfo:nil)
            p.group(376,848,-0.035,11.25,11.35) {
                kitten.draw(p,.sample(.sit,0.2,angle:0.06))
            }
            p.group(765,724,-0.12) {
                p.line([(0,220),(0,-62)],kitten.color,222)
                for d in [-1.0,0,1] { p.oval(61*d,19*d*d-107,25,30,"FFABA9") }
                p.oval(0,-22,59,45,"FFABA9")
            }
            p.group(737,428,2.85,0.76,0.76) { arrow(p) }
            p.line([(805,350),(841,282)],"FFFFFF",32)
            p.line([(833,424),(881,419)],"FFFFFF",32)
            c.endTransparencyLayer()
        }
        p.oval(294,101,531,193,"FFFFFF30")
        c.addPath(mask)
        c.setStrokeColor(p.color("FFFFFFA6"))
        c.setLineWidth(38)
        c.strokePath()
        p.curve((157,314),(181,146),(267,129),(421,129),"FFFFFFBE",24)
    }

    // Use the same silhouette, honey eyes, collar and tail as the menu bar pal.
    func draw(_ p: Pen) {
        let kitten = family_softcats[0]
        func tile(_ color:String, _ contents:()->Void) {
            p.group {
                p.c.addPath(mask)
                p.c.clip()
                p.c.setFillColor(p.color(color))
                p.c.fill(CGRect(x:0,y:0,width:1024,height:1024))
                contents()
            }
        }
        switch self {
        case .highFive:
            drawHighFive(p,kitten)
        case .companion:
            tile("DED5FF") {
                p.group(503,518,0,8.3,8.3) { kitten.draw(p,.sample(.idle,0.19,angle:0.54)) }
                p.dot(738,722,32,"FFFFFF")
                p.dot(738,722,21,"1B1924")
            }
        case .peek:
            tile("FFE1B3") {
                p.group(450,604,0,12.7,12.7) { kitten.draw(p,.sample(.idle,0.18,angle:0.39)) }
            }
        case .dash:
            tile("84D7C8") {
                p.group(511,525,0,6.45,6.45) { kitten.draw(p,.sample(.run,0.09,angle:0.69)) }
                p.group(720,643,-0.15,0.86,0.86) {
                    p.poly([(0,0),(0,169),(46,126),(80,203),(116,186),(82,111),(147,111)],"FFFFFF","FFFFFF",13)
                }
            }
        }
    }

    private func drawHighFive(_ p:Pen,_ kitten:Pal) {
        let coat = kitten.color
        let sky = ["FFF3BD","FFBF65","FC755D"]
        let c = p.c
        let scale = abs(c.ctm.a)
        p.group {
            c.setShadow(offset:.init(width:0,height:-10*scale),blur:18*scale,color:p.color("2A174749"))
            c.addPath(mask)
            c.setFillColor(p.color(sky[1]))
            c.fillPath()
        }
        p.group {
            c.addPath(mask)
            c.clip()
            let gradient = CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB)!,colors:sky.map{p.color($0)} as CFArray,locations:nil)!
            c.drawLinearGradient(gradient,start:.init(x:440,y:100),end:.init(x:620,y:924),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
            p.group {
                c.setShadow(offset:.init(width:0,height:-14*scale),blur:19*scale,color:p.color("2A154B5A"))
                c.beginTransparencyLayer(auxiliaryInfo:nil)
                p.group(381,853,-0.035,11.25,10.9) {
                    kitten.draw(p,.sample(.sit,0.2,angle:0.06))
                }
                p.group(770,728,-0.12) {
                    p.line([(0,210),(0,-55)],coat,206)
                    for d in [-1.0,0,1] { p.oval(57*d,16*d*d-109,21,26,"FFA5A3") }
                    p.oval(0,-27,52,41,"FFA5A3")
                }
                p.group(749,461,2.85,0.72,0.72) { arrow(p) }
                p.line([(785,384),(818,325)],"FFFFFF",23)
                p.line([(818,452),(870,448)],"FFFFFF",23)
                c.endTransparencyLayer()
            }
            c.addPath(mask)
            c.setStrokeColor(p.color("FFFFFF48"))
            c.setLineWidth(10)
            c.strokePath()
        }
    }

    private func arrow(_ p:Pen) {
        let pts:[Pt] = [(0,0),(14,322),(91,241),(145,356),(214,324),(161,211),(271,202)]
        p.group {
            p.c.setShadow(offset:.init(width:0,height:-6*abs(p.c.ctm.a)),blur:12*abs(p.c.ctm.a),color:p.color("23164559"))
            p.c.beginTransparencyLayer(auxiliaryInfo:nil)
            p.poly(pts,"FEFEFF","FEFEFF",29)
            p.c.endTransparencyLayer()
        }
    }
}
