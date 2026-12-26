import AppKit

let args = CommandLine.arguments
switch args.dropFirst().first {
case "--icon": icon(args[2])
case "--check-controls": checkControls(args[2])
case "--verify-all": validate(catalog,samples:24,eachDirection:true)
case "--verify-turns": validate(catalog,samples:8,eachDirection:true,directions:360,actions:[.run])
case "--verify-rolls": validate(catalog,samples:48,eachDirection:true,directions:24,actions:[.scroll])
case "--verify-pokemon": validate(catalog.filter(\.pokemon),samples:24,eachDirection:true)
case "--test":
    checkMotion()
    checkReactions()
    checkClickDirection()
    checkRolls()
    checkTyping()
    checkStrides()
    checkSilhouetteEdges()
    checkContactArt()
    checkClickFeedback()
    checkAnchors()
    checkDirectionalContacts()
    precondition(catalog.map(\.id) == ["dex-133","bunny-2","soot","snow","puddle","clover","biscuit","otter-1","shiba-1"])
    precondition(Set(catalog.map(\.toy)) == Set(RollingToy.allCases))
    precondition(catalog.allSatisfy { $0.power.isEmpty && $0.actions.count == 19 })
    validate(catalog,samples:32)
case "--sheets":
    edgeSheet(args[2]+"/Edges.png")
    gaitSheet(catalog.first { $0.id=="soot" }!,args[2]+"/Gait.png")
    sheet(catalog,[.idle],args[2]+"/Roster.png",columns:3,scale:256)
    sheet(catalog,[.run],args[2]+"/Running.png",columns:3,scale:256)
    sheet(catalog.filter { $0.family=="House Cats" },catalog[0].actions,args[2]+"/Cats.png",columns:6)
case "--movie": renderFrames(args[2])
case "--pal":
    guard let member = catalog.first(where:{$0.id == args[2]}) else { exit(2) }
    sheet([member],member.actions,args[3],columns:4,scale:220)
default:
    let app = NSApplication.shared
    let delegate = Desktop()
    app.setActivationPolicy(.accessory)
    app.delegate = delegate
    app.run()
}
