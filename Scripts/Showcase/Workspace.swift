import AppKit

// Synthetic desktop. The menu bar, files and Dock provide scale at the start
// and end of each take. No desktop pixels or user filenames are collected.
extension Pen {
    func symbol(_ name:String,_ x:Double,_ y:Double,_ size:Double,_ tint:String) {
        guard let base=NSImage(systemSymbolName:name,accessibilityDescription:nil),
              let shade=NSColor(cgColor:color(tint)) else {return}
        let settings=NSImage.SymbolConfiguration(pointSize:size,weight:.medium).applying(.init(paletteColors:[shade]))
        guard let icon=base.withSymbolConfiguration(settings) else {return}
        icon.draw(in:CGRect(x:x-icon.size.width/2,y:y-icon.size.height/2,width:icon.size.width,height:icon.size.height),
                  from:.zero,operation:.sourceOver,fraction:1,respectFlipped:true,hints:nil)
    }
}

func workspace(_ scene:Int,_ backgrounds:[CGImage])->CGImage {
    bitmap(width,height) {p in
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=NSGraphicsContext(cgContext:p.c,flipped:true)
        defer { NSGraphicsContext.restoreGraphicsState() }
        p.photo(backgrounds[scene],0,0,1440,900)
        let ink = scene==1 ? "FFFFFF":"172134"
        p.box(0,0,1440,31,0,scene==1 ? "110F324A":"F8FCFF45")
        p.symbol("apple.logo",27,15,16,ink)
        let app = ["Finder","Reminders","Coast FM","Trailbook"][scene]
        p.text(app,54,15,14,ink,.bold)
        let x = [134.0,161,146,146][scene]
        for (offset,label) in zip([0.0,47,94,151,203,280],["File","Edit","View","Go","Window","Help"]) {
            p.text(label,x+offset,15,14,ink,.medium)
        }
        for (i,item) in ["pawprint.fill","battery.100percent","wifi","magnifyingglass","switch.2"].enumerated(){
            p.symbol(item,1120+Double(i)*37,15,i==1 ? 18:14,ink)
        }
        p.text(["Fri  21 Aug   6:32 PM","Wed  12 Aug   9:48 PM","Sat  22 Aug   9:12 AM","Sun  23 Aug   7:41 AM"][scene],1420-121,15,13,ink,.medium)
        let folders=["Projects","Photos","Archive"]
        for (i,label) in folders.enumerated() {
            let y=102+Double(i)*103
            p.group {
                p.c.setShadow(offset:CGSize(width:0,height:-2),blur:4,color:p.color("070B2855"))
                p.box(1351,y-27,24,12,3,"3A8EDA")
                p.box(1351,y-23,54,39,4,"2885D2")
                p.box(1353,y-19,50,28,3,"D4F3FF")
                p.box(1350,y-16,56,36,4,"6FCBFD","B4F2FF",0.8)
                p.c.setShadow(offset:CGSize(width:0,height:-1),blur:3,color:p.color("000000DB"))
                p.text(label,1378,y+36,13,"FFFFFF",.semibold,true)
            }
        }
        let dock:[(String,String)] = [("face.smiling","369EF6"),("safari.fill","238DE3"),("message.fill","48CB60"),("envelope.fill","5087F6"),("calendar","EE665D"),("note.text","E6B026"),("checklist","667AC2"),("music.note","EF4361"),("map.fill","579575"),("gear","717884"),("trash","9EABBD")]
        p.box(382,809,676,82,26,"F8F8FF44","FFFFFF70",1.1)
        for (i,spec) in dock.enumerated() {
            let x=422+58.0*Double(i)+(i==10 ? 16:0)
            p.group {
                p.c.setShadow(offset:CGSize(width:0,height:-2),blur:4,color:p.color("100F3440"))
                p.box(x-24,821,48,48,12,spec.1,"FFFFFF50")
            }
            if i==0 {
                p.box(x-17,828,34,34,7,"CCEDFF")
                p.line([(x+2,828),(x-2,846),(x+2,846),(x+2,860)],"428CCE",1.5)
                for side in [-9.0,9] {p.line([(x+side,836),(x+side,839)],"143855",2.4)}
                p.curve((x-11,850),(x-5,856),(x+6,856),(x+11,850),"143855",2)
            } else if i==1 {
                p.dot(x,845,18,"","FFFFFF",1.8)
                for k in 0..<16 {
                    p.group(x,845,Double(k)*Double.pi/8) {p.line([(0,13),(0,15)],"FFFFFF",1)}
                }
                p.poly([(x-3,842),(x+12,833),(x+3,848)],"FF4749")
                p.poly([(x-3,842),(x-12,857),(x+3,848)],"FFFFFF")
            } else {p.symbol(spec.0,x,845,26,"FFFFFF")}
            if i==0 || i==[0,6,7,8][scene] {p.dot(x,879,2.4,"FAFAFA")}
        }
        p.line([(982,821),(982,878)],"FFFFFF68",1.3)
    }
}

func trailGuide(_ p:Pen,_ t:Double,_ art:[CGImage]) {
    let ink="24362F",muted="68796F",green="227957"
    p.pane(235,120,970,660)
    p.text("Trailbook",377,157,22,ink,.bold)
    p.symbol("sidebar.left",1090,157,19,muted)
    p.symbol("magnifyingglass",1150,157,18,muted)
    p.line([(236,194),(1204,194)],"2037271A",1)
    let travel = ramp(t,3.55,1.66)*540-ramp(t,6.42,1.14)*361
    let titles=["Cedar Point","Sunset Ridge","Starlight Lake","Juniper Falls","Seaglass Bay","Fox Run"]
    let trails=["5.6 km   ·   1 hr 40 min","8.2 km   ·   2 hr 20 min","4.3 km   ·   1 hr 10 min","7.5 km   ·   2 hr 15 min","3.8 km   ·   55 min","6.1 km   ·   1 hr 50 min"]
    p.group {
        p.c.clip(to:CGRect(x:252,y:195,width:935,height:558))
        p.text("Weekend walks",293,255-travel,39,ink,.bold)
        p.group(0,-travel) {
            for i in 0..<6 {
                let y=386+Double(i)*180
                if y-travel>862 || y-travel<89 {continue}
                let saved = i==0 || (i==2 && t>=8.48)
                p.photo(art[[3,0,1,3,2,0][i]],295,y-68,220,136,16)
                p.text(titles[i],554,y-22,26,ink,.semibold)
                p.text(trails[i],554,y+20,20,muted,.medium)
                p.symbol(saved ? "bookmark.fill":"bookmark",1114,y,23,saved ? green:muted)
                p.line([(296,y+90),(1142,y+90)],"263E3019",1)
            }
        }
    }
    if t>3.46 && t<7.93 { p.box(1187,201+travel*0.46,6,238,3,"4B5C5040") }
}

// The film camera follows the moving pal only partway. A slow, damped
// follow keeps a quick turn visible without a matching camera jerk.
struct Camera {
    var focus = SIMD2(720.0,450.0)
    mutating func step(_ scene:Int,_ t:Double,_ pos:CGPoint,seconds:Double)->(Double,Double,Double) {
        let zoomTime=[0.57,0.38,0.53,2.12][scene]
        let ease=ramp(t,zoomTime,1.26)*(1-ramp(t,seconds-(scene==3 ? 2.77:1.25),1.1))
        let zoom=1+ease*[0.71,0.84,0.78,0.79][scene]
        let target = SIMD2(pos.x-14,900-pos.y-25)
        focus += (target-focus)*0.058
        let x=(scene==3 ? 72.0:scene==1 ? 103.0:158.0)*tanh((720-focus.x)/150)*(zoom-1)
        let y=(scene==3 ? 37.0:112.0)*tanh((450-focus.y)/106)*(zoom-1)
        return (720+x,450+y,zoom)
    }
}
