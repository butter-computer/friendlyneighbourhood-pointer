import AppKit

extension Pen {
    func text(_ value:String,_ x:Double,_ y:Double,_ size:Double,_ fill:String,_ weight:NSFont.Weight = .regular,_ center:Bool=false) {
        let font=NSFont.systemFont(ofSize:size,weight:weight)
        let s=NSAttributedString(string:value,attributes:[.font:font,.foregroundColor:NSColor(cgColor:color(fill))!])
        s.draw(at:CGPoint(x:x-(center ? s.size().width/2:0),y:y-s.size().height/2))
    }
    func pane(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ dark:Bool=false) {
        group {
            c.setShadow(offset:CGSize(width:0,height:-22),blur:57,color:color("150D334D"))
            box(x,y,w,h,33,dark ? "1B1932F7":"FFFEFBF7",dark ? "D2C5FF5C":"FFFFFFCA",1.6)
        }
        for (i,tint) in ["FE6158","FFBC31","2BC840"].enumerated() {
            dot(x+39+Double(i)*27,y+37,8.4,tint,"00000013",1)
        }
    }
    func tickMark(_ x:Double,_ y:Double,_ size:Double,_ ink:String) {
        line([(x-size,y),(x-size*0.27,y+size*0.68),(x+size,y-size*0.76)],ink,size*0.34)
    }
}
func ramp(_ t:Double,_ start:Double,_ d:Double)->Double {
    let u=max(0,min(1,(t-start)/d))
    return u*u*(3-2*u)
}
func files(_ p:Pen,_ t:Double,_ art:[CGImage]) {
    let ink="302C38", muted="807C85"
    p.pane(251,213,938,474)
    let open=ramp(t,8.03,0.19)
    p.alpha(1-open) {p.text("Field notes",402,250,23,ink,.semibold)}
    for i in 0...2 {p.dot(1118+Double(i)*9,250,2.5,muted)}
    p.dot(1127,250,18,"","D1CDD1",1.7)
    p.line([(252,287),(1188,287)],"442F4F1F",1)
    let drag=t>=4.8 && t<6.96, dropped=t>=6.96
    let selected=t>=4.09 && !dropped
    let folder="To print"
    if open>0 {
        p.alpha(open) {
            p.text(folder,445,250,23,ink,.semibold)
            p.line([(414,240),(404,250),(414,260)],muted,2.5)
        }
    }
    func shot(_ x:Double,_ title:String,_ index:Int,_ chosen:Bool) {
        if chosen {p.box(x-99,354,198,148,16,"5275F521")}
        p.group {
            p.c.setShadow(offset:CGSize(width:0,height:-3),blur:10,color:p.color("10091B38"))
            p.box(x-89,364,178,128,7,"FFFFFF")
        }
        p.photo(art[index],x-84,369,168,118,3)
        if chosen {p.box(x-89,515,178,36,10,"466FF0")}
        p.text(title,x,533,21,chosen ? "FFFFFF":ink,.medium,true)
    }
    if !dropped || open>0 {
        p.alpha(drag ? 0.32 : dropped ? open:1) { shot(466,"Lookout.jpg",2,selected) }
    }
    if open<1 {
        p.alpha(1-open) {
            shot(720,"Moonrise.jpg",1,false)
            let hover=t>6.48 && !dropped
            let pop=1+0.12*sin(Double.pi*ramp(t,6.96,0.34))
            p.group(974,428,0,pop,pop) {
                if hover {p.box(-101,-79,202,158,22,"3972F622","447BFF",3)}
                p.box(-81,-59,74,45,11,"3499EB")
                p.box(-81,-47,162,105,12,"359EEE")
                p.box(-72,-37,144,68,5,"E3FCFF")
                p.group {
                    p.c.addPath(CGPath(roundedRect:CGRect(x:-82,y:-32,width:164,height:94),cornerWidth:12,cornerHeight:12,transform:nil))
                    p.c.clip()
                    p.gradient(["88DBFF","3B9FF5"],(0,-32),(0,61))
                }
                if dropped {
                    p.dot(0,14,20,"F3FAFF")
                    p.tickMark(0,14,10,"2586D8")
                }
            }
            p.text(folder,974,533,21,ink,.medium,true)
        }
    }
    p.line([(252,616),(1188,616)],"442F4F1F",1)
    let status = open>0 ? "1 image  ·  3.8 MB" : dropped ? "Moved Lookout.jpg to To print" : drag ? "Moving Lookout.jpg" : selected ? "1 of 3 selected  ·  3.8 MB":"3 items  ·  2 images, 1 folder"
    p.text(status,720,650,19,muted,.medium,true)
}
let presses = [1.32,2.95,4.62,6.15]
func night(_ p:Pen,_ t:Double) {
    p.pane(274,186,892,528,true)
    let ink="F7F6FF", lilac="C1AEFF", muted="AAA8C6"
    p.text("Night shoot",340,319,36,ink,.bold)
    p.text("Perseid meteor shower",340,365,20,muted,.medium)
    p.line([(695,296),(695,629)],"FFFFFF20",1.5)
    let done=presses.filter{t >= $0}.count
    let progress=presses.map{ramp(t,$0,0.34)}.reduce(0,+)
    p.dot(486,510,84,"292643","3B3959",10)
    if progress>0 {
        p.c.addArc(center:CGPoint(x:486,y:510),radius:84,startAngle:-Double.pi/2,endAngle:Double.pi*(progress/2-0.5),clockwise:false)
        p.c.setLineWidth(10); p.c.setStrokeColor(p.color(lilac)); p.c.strokePath()
    }
    if done<4 {
        p.text("\(done) / 4",486,498,35,ink,.semibold,true)
        p.text("packed",486,536,18,muted,.medium,true)
    } else {p.tickMark(486,509,29,lilac)}
    p.text("EQUIPMENT",752,319,16,lilac,.bold)
    for (i,item) in ["Camera body","Wide-angle lens","Tripod","Spare battery"].enumerated() {
        let y=389+Double(i)*74
        let u=ramp(t,presses[i],0.22)
        let selected=done>i
        if i>0 {p.line([(751,y-37),(1102,y-37)],"FFFFFF18",1)}
        p.text(item,753,y,22,selected ? muted:ink,.medium)
        let r=16+sin(u*Double.pi)*3
        p.dot(1075,y,r,selected ? lilac:"292643",selected ? lilac:"85809D",2.2)
        if selected {p.tickMark(1075,y,8,"251E46")}
    }
    p.star(1100,237,9,lilac);p.star(1081,217,5,ink)
}
func radio(_ p:Pen,_ t:Double,_ art:[CGImage]) {
    let index=t>=5.33 ? 2 : t>=2.22 ? 1:0
    let playing=t>=0.88
    let ink="123440",faint="65818B"
    p.pane(252,236,936,428)
    p.text("Coast FM",720,274,22,ink,.semibold,true)
    for i in 0...4 {
        let h=playing ? 6+abs(sin(9*t+Double(i)*0.72))*19:5
        p.box(1092+Double(i)*8,274-h/2,4,h,2,"288896")
    }
    p.photo(art[[2,0,1][index]],316,329,276,276,18,index==2 ? -165:0)
    let songs=["Tidal Pool","Apricot Sky","Into the Blue"]
    let artists=["North Pier","Daylight Club","Harbour Lights"]
    p.text(songs[index],650,363,36,ink,.bold)
    p.text(artists[index],650,407,23,faint,.medium)
    let elapsed = [78.0,0,0][index]+max(t-[0.88,2.22,5.33][index],0)
    p.box(651,461,464,6,3,"DBE3E3")
    p.box(651,461,464*elapsed/[218,187,253][index],6,3,"22768A")
    p.text(String(format:"%d:%02d",Int(elapsed)/60,Int(elapsed)%60),651,489,16,faint,.medium)
    p.text(["3:38","3:07","4:13"][index],1080,489,16,faint,.medium)
    p.dot(882,557,38,ink)
    if playing {
        for x in [871.0,886] {p.box(x,544,7,26,2,"FFFFFF")}
    } else {
        p.poly([(874,542),(897,557),(874,572)],"FFFFFF")
    }
    for s in [-1.0,1] {
        let x=882+s*115
        if s>0 {
            let pop = sin(ramp(t,2.22,0.38)*Double.pi)+sin(ramp(t,5.33,0.38)*Double.pi)
            if pop>0 {p.dot(x,557,30*pop,"BCDFE8")}
        }
        p.group(x,557,0,s,1) {
            p.poly([(-11,-12),(8,0),(-11,12)],ink)
            p.box(8,-12,5,24,2,ink)
        }
    }
}
