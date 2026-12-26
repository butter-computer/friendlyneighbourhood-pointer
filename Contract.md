Each silhouette family is one soft-prefixed .swift file under Characters/. Use import AppKit. NO asset files. Top-level constant named family_<slug> (slug lowercase letters/digits, same as filename without extension), type [Pal]. Add active families to the build script and the collection by ID. Other file-scoped helpers private. No global collisions. Swift 5 language. API provided by host in Sources/Kit.swift:

struct Pal {
 let id: String // unique lowercase kebab-case
 let name: String
 let family: String // display name for this family
 let stage: Int // 1-based
 let color: String // 6-hex-digit accent no #
 let power: String // empty for all current pals
 func draw(_ pen: Pen, _ pose: Pose)
 var actions: [Action] // excludes special for the active roster
}
enum Action: String, CaseIterable { case idle, walk, run, stretch, left, right, both, hold, drag, release, scroll, loading, gentle, dizzy, volume, special, sit, lieDown, sleep, wake }
struct Pose {
 let action: Action
 let time: Double // absolute seconds, monotonic
 let t: Double // seconds in this action
 let u: Double // normalized action progress 0..1. For loops wraps, for one-shots clamps. walk .62s run .38s scroll .58s loading 1.2s idle 3s sit 3s sleep 3s drag .72s hold 1.15s release .46s stretch 1.42s lieDown 1.6s left/right .4s both .5s volume .8s gentle 1.3s dizzy 1.9s wake .62s special 1.8s
 let dx: Double // normalized facing vector along horizontal, -1 left, +1 right
 let dy: Double // vertical, -1 up (facing away!), +1 down (facing viewer)
 var travel: Travel? // continuous gait blend from the live motion controller
 var effects: Bool // false inside individual rigs. The host draws shared reaction cues once.
 var bones: Bool // display rig in studio when enabled
 let speed: Double // normalized 0...1
 var phase: Double // u * 2pi
 var pulse: Double // sin(pi*u)
}
Pen coordinates x right y DOWN. origin center. Nominal character width ~80, height ~90 in [-50,50] each axis. Max clip +/-80 including FX. Keep the background fully transparent. No global transforms applied by host. Provide full facing changes including back view. Animate every available action. Skip special moves and external effects. Use one continuous silhouette with flat fur color and sparse accents. No limb shading, ground shadow or glow. Keep readable at 48 px. No text.
typealias Pt = (Double,Double)
final class Pen {
 let c: CGContext
 func oval(_ x:Double,_ y:Double,_ rx:Double,_ ry:Double,_ fill:String,_ stroke:String = "",_ w:Double = 2) // center, radii
 func dot(_ x:Double,_ y:Double,_ r:Double,_ fill:String,_ stroke:String = "",_ w:Double = 2)
 func poly(_ pts:[Pt],_ fill:String,_ stroke:String = "",_ w:Double = 2)
 func line(_ pts:[Pt],_ color:String,_ w:Double = 2) // rounded
 func curve(_ start:Pt,_ cp1:Pt,_ cp2:Pt,_ end:Pt,_ color:String,_ w:Double = 2)
 func group(_ x:Double = 0,_ y:Double = 0,_ angle:Double = 0,_ sx:Double = 1,_ sy:Double = 1,_ body:()->Void) // radians
 func alpha(_ a:Double,_ body:()->Void)
 func star(_ x:Double,_ y:Double,_ radius:Double,_ fill:String) // 4 point sparkle
 func color(_ hex:String) -> CGColor
}
Colors RRGGBB or RRGGBBAA without #, "" clear. Run Scripts/review.sh SLUG to check a character. See SoftRig.md for Silhouettes. Only the integration owner builds and installs the whole app.
