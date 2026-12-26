import AppKit

// A local pet is declarative data. No scripts, external resources or callbacks
// are loaded from the user's library. Decode only when opening the catalog.
enum CustomPals {
    static var folder:URL {
        FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0]
            .appendingPathComponent("Pawsy/Pals",isDirectory:true)
    }
    static let prompt = """
    Add a custom animated pet to my installed Pawsy app. Ask what pet and details I want if I haven't specified them. Read ~/Applications/Pawsy.app/Contents/Resources/CustomPals.md and the adjacent pebble.json example as the format reference. Create a unique design with its own markings, toy, gait and animated details. Use the installed Pawsy executable's --preview-pal to validate all motions and inspect the resulting image. Fix any clipping or awkward poses, then use --add-pal to save the new JSON in ~/Library/Application Support/Pawsy/Pals/. Verify it with --list-pals and tell me to reopen the menu and select it. Don't change the app bundle, rebuild, overwrite another pet or request permissions.
    """
    @discardableResult static func copyPrompt(to board:NSPasteboard = .general) -> Bool {
        board.clearContents()
        return board.setString(prompt,forType:.string)
    }
    struct Invalid:LocalizedError {
        let reason:String
        init(_ reason:String) { self.reason = reason }
        var errorDescription:String? { reason }
    }
    private struct Part:Decodable {
        enum Anchor:String,Decodable { case head, body }
        let anchor:Anchor
        let color:String
        let at:[Double]
        let radius:Double
        let end:[Double]?
        let tip:Double?
        let mirror:Bool?
        let motion:[String:[[Double]]]?

        func validate() throws {
            func vector(_ v:[Double],_ limit:Double)->Bool {
                v.count == 3 && v.allSatisfy { $0.isFinite && abs($0)<=limit }
            }
            guard vector(at,26), vector(end ?? at,30), validColor(color),
                  (0.3...10).contains(radius), (0.3...10).contains(tip ?? radius),
                  end != nil || tip == nil else { throw Invalid("Invalid part position, radius, tip or color") }
            for (action,frames) in motion ?? [:] {
                guard let key = Action(rawValue:action), key != .special,
                      (2...16).contains(frames.count), frames.allSatisfy({vector($0,8)}),
                      frames.first == [0,0,0], frames.first == frames.last else { throw Invalid("Invalid or unclosed motion track for "+action) }
            }
        }
        func offset(_ pose:Pose) -> V {
            guard let frames = motion?[pose.action.rawValue] else { return .zero }
            let f = max(0,min(1,pose.u))*Double(frames.count-1)
            let i = min(Int(f),frames.count-2)
            let phase = f-Double(i)
            let t = phase*phase*(3-2*phase)
            return V(frames[i])*(1-t)+V(frames[i+1])*t
        }
        func draw(_ part:SoftPart) {
            let delta = offset(part.a)
            func place(_ side:Double) {
                if let end {
                    let point = V(end)+delta
                    part.taper((side*at[0],at[1],at[2]),(side*point.x,point.y,point.z),radius,tip ?? radius,color)
                } else {
                    let point = V(at)+delta
                    part.ball(side*point.x,point.y,point.z,radius,color)
                }
            }
            place(1)
            if mirror == true { place(-1) }
        }
    }
    private static func validColor(_ value:String)->Bool {
        value.utf8.count == 6 && value.utf8.allSatisfy { (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0) }
    }
    private struct Design:Decodable {
        let version:Int
        let id,name,coat,eyes,toy,gait:String
        let tail,plume,curl,bounce,head,leg:Double?
        let tailTip,outline:String?
        let parts:[Part]

        func make() throws -> Pal {
            guard version == 1, id.range(of:"^[a-z][a-z0-9-]{0,39}\\z",options:.regularExpression) != nil,
                  !name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty, name.count<=18,
                  name.rangeOfCharacter(from:.controlCharacters) == nil else { throw Invalid("Invalid version, id or display name") }
            guard validColor(coat), validColor(eyes), validColor(tailTip ?? coat), validColor(outline ?? coat),
                  let gait = Gait(rawValue:gait), let toy = RollingToy(rawValue:toy),
                  (0...44).contains(tail ?? 32), (1...8).contains(plume ?? 5), (0...2.5).contains(curl ?? 1.2),
                  (0.6...1.6).contains(bounce ?? 1), (16...22).contains(head ?? 19),
                  (16...23).contains(leg ?? 20), parts.count<=40 else { throw Invalid("Check colors, gait, toy, proportions and part count") }
            for part in parts { try part.validate() }
            var rig = SoftRig()
            rig.profile = true
            rig.fur = coat
            rig.contour = outline
            rig.eye = eyes
            rig.gait = gait
            rig.head = head ?? 19
            rig.leg = leg ?? 20
            rig.back = 12
            rig.paw = 5
            rig.tail = tail ?? 32
            rig.tip = tailTip ?? ""
            rig.plume = plume ?? 5
            rig.curl = curl ?? 1.2
            rig.bounce = bounce ?? 1
            let face = parts.filter { $0.anchor == .head }
            let body = parts.filter { $0.anchor == .body }
            rig.headArt = { h in for part in face { part.draw(h) } }
            rig.bodyArt = { b in for part in body { part.draw(b) } }
            return Pal(id:"custom-"+id,name:name,family:"Custom",stage:1,color:coat,power:"",toy:toy,draw:rig.draw)
        }
    }

    static func read(_ url:URL) throws -> (pal:Pal,data:Data) {
        let values = try url.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey])
        guard values.isRegularFile == true, values.isSymbolicLink != true,
              let size = values.fileSize, size<=65536 else { throw Invalid("Use a regular JSON file up to 64 KiB") }
        let data = try Data(contentsOf:url)
        let design = try JSONDecoder().decode(Design.self,from:data)
        return (try design.make(),data)
    }
    static func load(from directory:URL = folder) -> [Pal] {
        let urls = (try? FileManager.default.contentsOfDirectory(at:directory,includingPropertiesForKeys:[.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey],options:.skipsHiddenFiles)) ?? []
        var pets = [Pal]()
        for url in urls.filter({$0.pathExtension == "json"}).sorted(by:{$0.lastPathComponent<$1.lastPathComponent}) {
            guard let pet = try? read(url).pal, url.lastPathComponent == pet.id+".json" else { continue }
            pets.append(pet)
        }
        return pets
    }
    static func save(_ pet:Pal,_ data:Data,in directory:URL = folder) throws {
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        let url = directory.appendingPathComponent(pet.id+".json")
        try data.write(to:url,options:.withoutOverwriting)
        print("Saved \(pet.name) at \(url.path). Reopen Pawsy’s menu to select it.")
    }
    static func command(_ args:[String]) throws {
        if args[1] == "--list-pals" {
            for pet in catalog+load() { print(pet.id,pet.name) }
            return
        }
        let preview = args[1] == "--preview-pal"
        guard args.count == (preview ? 4:3) else { throw Invalid("Expected --preview-pal design.json preview.png or --add-pal design.json") }
        let (pal,data) = try read(URL(fileURLWithPath:args[2]))
        validate([pal],samples:16,eachDirection:true)
        if preview {
            let out = URL(fileURLWithPath:args[3])
            guard out.pathExtension.lowercased()=="png", !FileManager.default.fileExists(atPath:out.path),
                  FileManager.default.isWritableFile(atPath:out.deletingLastPathComponent().path) else {
                throw Invalid("Choose a new .png path in a writable directory")
            }
            sheet([pal],pal.actions,out.path,columns:5,scale:190)
        } else {
            try save(pal,data)
        }
    }
}
