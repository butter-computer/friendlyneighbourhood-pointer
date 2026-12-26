import AppKit

// Render with the shipping rigs. Rows 0–6 and 7–13 sweep front to back.
// The browser mirrors these views for the left half of the compass.
let out = CommandLine.arguments[1]
let names = catalog.map { ["id":$0.id, "name":$0.name] }
try JSONSerialization.data(withJSONObject:names,options:[.sortedKeys]).write(to:URL(fileURLWithPath:out+"/pals.json"))

func draw(_ pal:Pal,_ pen:Pen,_ pose:Pose,_ x:Int,_ y:Int,_ size:Int,_ extent:Double) {
    let k = Double(size)/extent
    pen.group(Double(x)+Double(size)/2,Double(y)+Double(size)/2,0,k,k) { pal.draw(pen,pose) }
}

func frame(_ row:Int,_ index:Int) -> Pose {
    let phase = Double(index)/12
    if row<14 {
        let angle = Double(row%7)*Double.pi/6
        return .sample(row<7 ? .walk:.run,phase,angle:angle)
    }
    if row == 24 {
        // The page places the dragged toy on top of this extended paw.
        var pose = Pose.sample(.walk, phase, angle: 0.82)
        pose.action = .drag
        pose.reach = Reach(x: 6, y: 30, amount: 1)
        return pose
    }
    var a = Pose.sample([Action.left,.right,.both,.drag,.scroll,.scroll,.idle,.idle,.sleep,.stretch][row-14],phase,angle:0.44)
    if row==18 || row==19 { a = .sample(.scroll,(Double(row-18)+phase)/2,angle:0.62) }
    if row==20 || row==21 { a.love = (Double(row-20)+phase)/2 }
    if row==17 {
        a = .sample(.walk,phase,angle:0.82)
        a.action = .drag
        a.carry = Carry(kind:.yarn,lift:1,sway:0,beat:0,side:1,rotation:phase*2*Double.pi)
    }
    if (14...17).contains(row) {
        let reach = row==17 ? 1:min(1,min(phase,1-phase)*5)
        a.reach=Reach(x: row == 17 ? 16 : 6, y: 30, amount: reach)
    }
    return a
}
writePNG(bitmap(144*7,144*2) { pen in
    for (i,pal) in catalog.enumerated() {
        draw(pal,pen,.sample(.idle,0.22,angle:0.34),(i%7)*144,(i/7)*144,144,103)
    }
},out+"/picker.png")
for pal in catalog {
    autoreleasepool {
        writePNG(bitmap(384*4,384*4) { pen in
            for i in 0..<16 {
                draw(pal,pen,.sample(.idle,Double(i)/16,angle:0.42),(i%4)*384,(i/4)*384,384,114)
            }
        },out+"/"+pal.id+"-idle.png")
        // Motion is often viewed at speed. Keep the gestures sharper for
        // close inspection without decoding hundreds of full-size frames.
        for (suffix, side, rows) in [("", 192, 0..<14), ("-actions", 288, 14..<25)] {
            writePNG(bitmap(side * 12, side * rows.count) { pen in
                for row in rows {
                    for i in 0..<12 {
                        // Side-on sprints and hearts need space beyond the body.
                        let wide = (9...11).contains(row) || (20...21).contains(row)
                        draw(pal, pen, frame(row, i), i * side, (row - rows.lowerBound) * side,
                             side, wide ? 152 : 124)
                    }
                }
            }, out + "/" + pal.id + suffix + ".png")
        }
    }
}
