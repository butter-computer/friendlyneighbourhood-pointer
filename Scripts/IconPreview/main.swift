import AppKit
let catalog = family_softcats
let out = bitmap(400*AppIcon.allCases.count,550) { p in
    p.c.setFillColor(p.color("F3F2F8"))
    p.c.fill(CGRect(x:0,y:0,width:400*AppIcon.allCases.count,height:550))
    for (i,style) in AppIcon.allCases.enumerated() {
        let key = ["A","B","C","D"][i]
        writePNG(bitmap(1024,1024) { style.draw($0) },".build/icons/"+key+".png")
        p.group(Double(i*400),0,0,400/1024,400/1024) { style.draw(p) }
        p.group(Double(i*400+184),467,0,32/1024,32/1024) {style.draw(p)}
        let title = NSAttributedString(string:[ "A   •   Companion","B   •   Peek","C   •   Dash","D   •   High Five"][i],attributes:[.font:NSFont.systemFont(ofSize:25,weight:.semibold),.foregroundColor:NSColor(calibratedRed:0.15,green:0.12,blue:0.23,alpha:1)])
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=NSGraphicsContext(cgContext:p.c,flipped:true)
        title.draw(at:CGPoint(x:Double(i*400+200)-title.size().width/2,y:406))
        NSGraphicsContext.restoreGraphicsState()
    }
}
writePNG(out,"Previews/Icon-Options.png")
