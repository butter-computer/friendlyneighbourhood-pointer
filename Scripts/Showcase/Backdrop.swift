import AppKit

// Original landscape wallpapers and miniature album sleeves for the demo.
let width = 1440, height = 900
extension Pen {
    func box(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ radius:Double,_ fill:String,_ edge:String = "",_ stroke:Double = 1) {
        c.addPath(CGPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerWidth:radius,cornerHeight:radius,transform:nil))
        c.setFillColor(color(fill))
        if edge.isEmpty {c.fillPath()}
        else {c.setStrokeColor(color(edge));c.setLineWidth(stroke);c.drawPath(using:.fillStroke)}
    }
    func gradient(_ colors:[String],_ from:Pt,_ to:Pt) {
        let g = CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors.map{color($0)} as CFArray,locations:nil)!
        c.drawLinearGradient(g,start:CGPoint(x:from.0,y:from.1),end:CGPoint(x:to.0,y:to.1),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
    }
    func photo(_ image:CGImage,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ r:Double = 0,_ themeOffset:Double = 0) {
        group(x,y+h,0,1,-1) {
            let rect = CGRect(x:0,y:0,width:w,height:h)
            if r>0 {
                c.addPath(CGPath(roundedRect:rect,cornerWidth:r,cornerHeight:r,transform:nil))
                c.clip()
            }
            if w==h {
                // Crop the sleeve around the sun or moon.
                let target = w*Double(image.width)/Double(image.height)
                c.draw(image,in:CGRect(x:themeOffset,y:0,width:target,height:h))
            } else { c.draw(image,in:rect) }
        }
    }
}
func landscape(_ theme:Int) -> CGImage {
    var seed: UInt64 = 583475 + UInt64(theme)
    func rand()->Double {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return Double(seed>>32)/4294967296
    }
    let sky = [["9F9FCB","F9AC9A","FFE9AE"],["141437","473D89","D099CB"],["559DD3","9AD3E4","FCF3D1"],["8AC3B5","FFE2AC","FFE7A6"]][theme]
    let sea = [["FFC39C","BE8190","5A507F"],["8C6ABA","453E8F","202452"],["65C9CA","188DA5","114568"],["C8D99D","64A79C","225451"]][theme]
    let hills = [["E19383","B56873","814F6B","503F62","2E2C4D"],["69539F","513E86","39306D","272553","181932"],["8CBFAE","539F97","3B8482","14586D","102F4B"],["A8BB86","769977","527B62","2B594E","153933"]][theme]
    return bitmap(width,height){p in
        let c=p.c
        p.gradient(sky,(0,0),(0,567))
        let sunX = [220.0,1214,202,242][theme], sunY = [176.0,152,164,149][theme]
        if theme==1 {
            for _ in 0..<460 {
                let x=rand()*1440, y=rand()*500
                p.dot(x,y,rand()*1.6+0.3,"FFF5E0A0")
                if rand()<0.043 {p.star(x,y,rand()*4+3,"FFF7DD")}
            }
            for i in 0..<110 {
                let v=Double(i)
                p.line([(900-v,16+v*0.5),(912-v,10+v*0.5)],"E8D1FF0C",2)
            }
        } else {
            for _ in 0..<19 {
                let x=rand()*1730-120, y=rand()*322+82
                let size=rand()*170+58
                p.oval(x,y,size,rand()*3+1,"FFF4DA4B")
                for _ in 0..<6 {
                    let shift=rand()*size*1.2-size*0.6
                    p.oval(x+shift,y-3,size*0.35,rand()*10+3,"FFF6EC22")
                }
            }
        }
        let g=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:[p.color("FFE5B980"),p.color("FFD19400")] as CFArray,locations:nil)!
        let center=CGPoint(x:sunX,y:sunY)
        c.drawRadialGradient(g,startCenter:center,startRadius:0,endCenter:center,endRadius:255,options:[])
        p.dot(sunX,sunY,theme==1 ? 47:66,"FFF6D7")
        if theme==1 {
            for _ in 0..<14 {
                let a=rand()*6.28,d=rand()*38
                p.dot(sunX+cos(a)*d,sunY+sin(a)*d,rand()*7,"CC9DA92D")
            }
        }
        if theme != 1 {
            for i in 0...4 {
                let x=1095.0+Double(i)*43,y=133+rand()*55,k=rand()*9+9
                p.curve((x-k,y-4),(x-k*0.6,y-7),(x-4,y),(x,y+3),"45426995",2)
                p.curve((x,y+3),(x+5,y),(x+8,y-9),(x+k,y-8),"45426995",2)
            }
        }
        let water=540.0
        p.group {
            c.clip(to:CGRect(x:0,y:water,width:1440,height:360))
            p.gradient(sea,(0,water),(0,900))
            for _ in 0..<2300 {
                let x=rand()*1440, y=water+rand()*360
                let lit=abs(x-sunX)<rand()*(80+(y-water)*0.29)
                p.oval(x,y,rand()*24+1,rand()*1.3+0.22,lit ? "FFF6CA79":"F2EFFF20")
            }
        }
        func tree(_ x:Double,_ y:Double,_ h:Double,_ ink:String) {
            p.poly([(x,y-h),(x-h*0.026,y+3),(x+h*0.027,y+3)],ink)
            for i in 1...15 {
                let f=Double(i)/17
                let l=(0.065+rand()*0.15)*f*h
                let v=y-h*(1-f)
                p.poly([(x,v-h*0.28),(x-l,v+h*rand()*0.13),(x,v),(x+l*0.91,v+h*0.09)],ink)
            }
        }
        for j in 0...4 {
            var pts=[Pt]()
            let k=Double(j)
            let start = j==4 ? 946 : 543+18*k+14*k*k
            for x in stride(from:-10.0,through:1450.0,by:2.0) {
                let s=x/1440
                let slope=pow(abs(2*s-1),1.5+0.33*k)
                let v=sin(12*s+1.4*k)*53+cos(5*s+4*k)*28+sin(51*s+1.3*k)*21+sin(109*s)*7+sin(255*s+k)*2
                let y=min(start,start+135-(338-30*k+v)*slope+rand()*3)
                pts.append((x,y))
                if j>=2 && y<start-16 && rand()<0.65 {
                    tree(x,y+6,(12+rand()*10)*pow(k-1,1.6),hills[j])
                }
            }
            if j==4 {
                for _ in 0..<22 {
                    let x = rand()*116
                    tree(x,926,rand()*238+145,hills[j])
                    tree(1440-x,919,rand()*310+145,hills[j])
                }
            }
            let floor = start
            p.poly(pts+[(1450,floor),(-10,floor)],hills[j])
        }
        // Fine grain on the wallpaper only, kept stationary across frames.
        let data = c.data!.assumingMemoryBound(to:UInt8.self)
        for i in 0..<width*height {
            let delta = Int(rand()*11)-5
            for j in 0..<3 {data[i*4+j]=UInt8(clamping:Int(data[i*4+j])+delta)}
        }
    }
}
