## Choosing a rig

Use original designs or adapt material supplied by the user. Keep recognizable traits in the silhouette. Test every action with Scripts/review.sh and inspect both exported sheets at pointer scale. Use one character family per soft-prefixed file. See Contract.md for naming and geometry.

- Use SoftRig for quadrupeds. See Characters/softfox.swift and Characters/softpokeevee.swift. Set `rig.profile = true` to use contour-clipped eyes, staggered paw placement and extra stride clearance. FaceTurn uses the real head yaw and pitch and can locate the eyes or a custom nose. Set neck to add height above the shoulders or eye to an empty string to supply custom eye art. Use SoftPart.linked with the same signature as taper for animated tail segments that should also appear in Joints.
- Use StarterRig for upright animals with long torsos. Use the portrait closure to customize the eyes, muzzle and contour. Both StarterRig and SoftRig pass a Pen and a SoftPart. With SoftRig, enable profile and set eye to an empty string for a fully custom face.
- Use PocketRig for compact bipeds, round shapes and hovering bodies. See Characters/softpokepika.swift for an upright walk that transitions into a bound, and Characters/softpokeghost.swift for a floating body. Use faceArt with FaceTurn.clipped for surface features or portrait to replace the full head silhouette. PocketFrame.bone records the real endpoints drawn for the Joints overlay. Anatomical coordinates are in the same units as SoftRig.
- Shared 3D points use V, a SIMD3<Double>. Scene projects into Pen space. SoftPart.world transforms attachment points. Scene.polygon depth sorts a solid polygon by its center. Check all angles for depth conflicts around large parts.

## Continuous body

All three rigs submit the spine and limbs to `Scene.skin` and the head volume to `Scene.crown`. The renderer traces a smooth union as one path using the first body color. Use the same coat at every joint. Preserve identity marks like stripes and ear tips. Leave off leg shading, outlines, shadows and glows. Use `Gesture` and `Travel` to carry loading, grip and recovery through the spine. Check interrupted clicks, slow drags, quick flicks and both directions of travel. Use `Scripts/demo.sh` after a full build to inspect the active collection in motion.

## SoftRig options

var gait:Gait = .gallop // choose .gallop, .bound, .canter, .trot, .amble or .scurry to fit anatomy. For secondary motion use a.travel ?? .preview(a).
var fur:String = "18171B" // default cat, choose rich flat fur
var under:String = "08070B" // optional accent color for custom art
var eye:String = "FFCB49" // iris contrasting
var accent:String = "FFC049" // sparks on clicks
var head:Double = 18 // radius
var headY:Double = 0.96 // height ratio, head width scales by head
var rump:Double = 13 // hip radius
var chest:Double = 12 // chest radius
var back:Double = 15 // half length shoulder-hip, in 9...18
var leg:Double = 22 // standing hip height, >= rump + 4
var paw:Double = 4.4 // radius
var stride:Double = 1.0 // .6...1.15
var bounce:Double = 1.0 // .6...1.5
var tail:Double = 36 // length; 0 none. animated tip ends slightly higher than hip, waves.
var plume:Double = 3.4 // radius (base and tip taper); 2...10
var tip:String = "" // color for last quarter, empty means fur
var curl:Double = 1.1 // 0 horizontal, 1.5 raised, 2.6 curled, aim <= 2.75
var headArt: (SoftPart)->Void = {_ in} // render ears, horns, nose etc. all species define this to add ears etc. host adds eyes
var bodyArt: (SoftPart)->Void = {_ in} // render distinctive silhouette features, optional
var power: (Pen,Pose)->Void = {_,_ in} // Originals only. Pokémon leave this unset. Foreground particles during special only; host does coordinated leap. custom per stage including color, shape and motion. max ±78 coordinates. sparse.
All are mutable properties, use var rig = SoftRig(); rig.fur = ...; etc. Return Pal(...,draw:rig.draw).

SoftPart provides 3D primitives for headArt and bodyArt, in local scaled axes. NO drawing with Pen in these two art functions. Coordinate system from animal POV x lateral (+ to viewer right in front view), y UP, z forward. For head origin is head center and head is normalized to radii x=18,y=17,z=16. eyes near (±8,1,14), placed automatically. ears should attach near (±10,10,0), top should not exceed y=28 (30 for small heads). For body origin halfway between hip and chest at spine height; z= -back at hip, +back at chest, y=0, x=0. All spheres automatically depth-sorted, attached to moving pose and rotate with animal, no stroke. Relative depth internally handled, parent head drawn at z=0 (if front-facing), to put something on surface place it at surface. Each SoftPart has:
  var a: Pose
  var sway: Double // smooth oscillating -1...1
  var flick: Double // ear flick signal 0...1
  func ball(_ x:Double,_ y:Double,_ z:Double,_ radius:Double,_ color:String)
  func oval(_ x:Double,_ y:Double,_ z:Double,_ rx:Double,_ ry:Double,_ rz:Double,_ color:String) // ellipsoid
  func taper(_ start:(Double,Double,Double), _ end:(Double,Double,Double), _ base:Double, _ tip:Double, _ color:String) // smooth cone capsule with rounded tip
All shapes stay opaque. Use similar fur color for ears etc. Ensure anatomy feels alive. Aim for differentiated forms (distinct heads, muzzle, ears, tail).
