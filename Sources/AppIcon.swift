import AppKit

func icon(_ path:String) {
    writePNG(bitmap(1024,1024) { AppIcon.hug.draw($0) },path)
}

enum AppIcon: CaseIterable {
    case hug, chase, highFive

    private var sky:[String] {
        switch self {
        case .hug: return ["E1D7FF","B59AFD","7857E8"]
        case .chase: return ["E4FFED","8FE7D5","28ABBA"]
        case .highFive: return ["FFF3BD","FFBF65","FC755D"]
        }
    }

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

    private var coat:String { "1B1926" }
    func draw(_ p:Pen) {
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
                switch self {
                case .hug:
                    p.curve((415,729),(292,806),(154,706),(193,621),coat,62)
                    p.oval(441,682,178,141,coat)
                    p.dot(572,634,56,coat)
                    p.curve((290,591),(336,683),(462,700),(568,609),"FF7765",29)
                    p.dot(451,677,29,"FFCD54")
                    p.dot(442,668,9,"FFF4BC")
                    p.group(426,480,0.13,0.96,0.96) { head(p,look:13) }
                    p.group(611,514,-0.04,0.90,0.90) { arrow(p) }
                    p.curve((502,753),(518,716),(595,676),(646,677),coat,105)
                case .chase:
                    p.curve((387,596),(328,505),(178,550),(201,363),coat,63)
                    p.curve((427,566),(403,588),(336,663),(254,684),coat,96)
                    p.curve((408,608),(421,648),(412,693),(380,742),coat,82)
                    p.curve((395,577),(459,559),(469,582),(567,536),coat,222)
                    p.curve((511,569),(544,567),(601,602),(612,655),coat,85)
                    p.curve((447,545),(547,545),(616,585),(703,529),coat,85)
                    p.curve((419,494),(460,566),(529,575),(576,571),"FF7060",23)
                    p.dot(546,570,24,"FFD364")
                    p.group(527,426,0.15,0.75,0.75) { head(p,look:30) }
                    p.group(694,517,-0.02,0.61,0.61) { arrow(p) }
                case .highFive:
                    p.group(381,764,-0.06,1.11,1.11) { head(p,look:18) }
                    p.group(770,728,-0.12) {
                        p.line([(0,210),(0,-55)],coat,206)
                        for d in [-1.0,0,1] { p.oval(57*d,16*d*d-109,21,26,"FFA5A3") }
                        p.oval(0,-27,52,41,"FFA5A3")
                    }
                    p.group(749,461,2.85,0.72,0.72) { arrow(p) }
                    p.line([(785,384),(818,325)],"FFFFFF",23)
                    p.line([(818,452),(870,448)],"FFFFFF",23)
                }
                c.endTransparencyLayer()
            }
            c.addPath(mask)
            c.setStrokeColor(p.color("FFFFFF48"))
            c.setLineWidth(10)
            c.strokePath()
        }
    }

    private func head(_ p:Pen,look:Double) {
        let c = p.c
        for side in [-1.0,1] {
            p.group(0,0,0,side,1) {
                c.move(to:.init(x:35,y:-135))
                c.addCurve(to:.init(x:184,y:-266),control1:.init(x:86,y:-198),control2:.init(x:140,y:-252))
                c.addCurve(to:.init(x:210,y:-250),control1:.init(x:196,y:-270),control2:.init(x:207,y:-264))
                c.addCurve(to:.init(x:216,y:-26),control1:.init(x:225,y:-185),control2:.init(x:229,y:-72))
                c.closePath()
                c.setFillColor(p.color(coat)); c.fillPath()
                p.poly([(96,-142),(176,-213),(185,-94)],"F9929D","F9929D",13)
            }
        }
        c.move(to:.init(x:0,y:-179))
        c.addCurve(to:.init(x:236,y:24),control1:.init(x:159,y:-179),control2:.init(x:236,y:-99))
        c.addCurve(to:.init(x:0,y:184),control1:.init(x:236,y:150),control2:.init(x:138,y:184))
        c.addCurve(to:.init(x:-236,y:24),control1:.init(x:-138,y:184),control2:.init(x:-236,y:150))
        c.addCurve(to:.init(x:0,y:-179),control1:.init(x:-236,y:-99),control2:.init(x:-159,y:-179))
        c.closePath(); c.setFillColor(p.color(coat)); c.fillPath()
        for d in [-1.0,1] {
            p.group(look+94*d,11) {
                p.oval(0,0,47,63,"FFCD64")
                p.oval(8,1,26,44,"251827")
                p.dot(-5,-23,12,"FFFDEE")
            }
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
