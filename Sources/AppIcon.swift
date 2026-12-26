import AppKit

func icon(_ path:String) {
    writePNG(bitmap(1024,1024) { AppIcon.companion.draw($0) },path)
}

enum AppIcon: CaseIterable {
    case companion, peek, dash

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


    // Use the same silhouette, honey eyes, collar and tail as the menu bar pal.
    func draw(_ p: Pen) {
        let kitten = family_softcats[0]
        p.group {
            let background: String
            switch self {
            case .companion: background = "DED5FF"
            case .peek: background = "FFE1B3"
            case .dash: background = "84D7C8"
            }
            p.c.addPath(mask)
            p.c.clip()
            p.c.setFillColor(p.color(background))
            p.c.fill(CGRect(x:0,y:0,width:1024,height:1024))
            switch self {
            case .companion:
                p.group(503,518,0,8.3,8.3) { kitten.draw(p,.sample(.idle,0.19,angle:0.54)) }
                p.dot(738,722,32,"FFFFFF")
                p.dot(738,722,21,"1B1924")
            case .peek:
                p.group(450,604,0,12.7,12.7) { kitten.draw(p,.sample(.idle,0.18,angle:0.39)) }
            case .dash:
                p.group(511,525,0,6.45,6.45) { kitten.draw(p,.sample(.run,0.09,angle:0.69)) }
                p.group(720,643,-0.15,0.86,0.86) {
                    p.poly([(0,0),(0,169),(46,126),(80,203),(116,186),(82,111),(147,111)],"FFFFFF","FFFFFF",13)
                }
            }
        }
    }
}
