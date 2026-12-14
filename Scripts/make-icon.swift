// Draws the app icon and writes Resources/AppIcon.icns.
// Usage: swift Scripts/make-icon.swift (run from the repo root)
//
// The icon: a white plate with a black line-art display on a stand, its screen light gray,
// struck through by a 45° slash. Beside the slash runs a narrow band of the screen's gray,
// point-symmetric (right of the slash at the top crossing, left of it at the bottom one),
// which cuts the bezel so the slash reads as separate from it. The bezel's cut ends are rounded off.
// All geometry is in a 1024-point space; macOS icons sit on an 824-point rounded square in its center.
import AppKit

func gray(_ v: CGFloat) -> CGColor { CGColor(red: v, green: v, blue: v, alpha: 1) }
func roundedRect(_ r: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
}
func norm(_ p: CGPoint) -> CGPoint { let l = hypot(p.x, p.y); return CGPoint(x: p.x / l, y: p.y / l) }
func add(_ p: CGPoint, _ d: CGPoint, _ k: CGFloat) -> CGPoint { CGPoint(x: p.x + d.x * k, y: p.y + d.y * k) }

// Colors
let ink = gray(0.11)                       // the display, stand and slash
let screen = gray(0.82)                    // the screen and the band
let plateTop = gray(1), plateBottom = gray(0.97)
let plateRim = CGColor(gray: 0, alpha: 0.10)    // a faint edge, so the white plate holds on light wallpapers
let plateShadow = CGColor(gray: 0, alpha: 0.28)  // a soft drop shadow under the plate, as in Apple's icon template

// The display
let bezel: CGFloat = 40                    // line width of the display's frame and the stand
let screenSize = CGSize(width: 520, height: 330)
let screenRadius: CGFloat = 40
let neck: CGFloat = 80                     // from the frame's bottom edge to the foot's center line
let foot: CGFloat = 170                    // between the centers of the foot's round ends
let glyphCenterY: CGFloat = 498            // the display and stand together are centered here, so their mass sits just above the plate's center

// The slash and the band beside it
let slashWidth: CGFloat = 40                // the same as the bezel, so the strokes weigh the same
let slashOvershoot: CGFloat = 36           // how far the slash's line runs past the frame, before its round caps
let bandWidth: CGFloat = 22
let bandFlare: CGFloat = 4                 // the band widens by this much toward the slash's ends, against the illusion that it narrows

// The bezel's cut ends. Each corner is a circular arc whose ends ease in (curvature rises from 0),
// sized by where it leaves the bezel's edge; the ramps are in multiples of the arc's radius.
struct Corner { var size: CGFloat; var easeEdge: CGFloat; var easeCut: CGFloat }
let acuteCorner = Corner(size: 34, easeEdge: 0.6, easeCut: 0.6)   // on the frame's outer edge
let obtuseCorner = Corner(size: 12, easeEdge: 0, easeCut: 0)      // on the frame's inner edge
let endBulge: CGFloat = 1                  // the cut end swells outward this much at its middle, so it doesn't look dented

// Derived geometry
let total = screenSize.height + bezel + neck + bezel / 2
let frameTop = glyphCenterY + total / 2
let body = CGRect(x: 512 - screenSize.width / 2, y: frameTop - bezel / 2 - screenSize.height,
                  width: screenSize.width, height: screenSize.height)
let outer = body.insetBy(dx: -bezel / 2, dy: -bezel / 2)
let outerRadius = screenRadius + bezel / 2
let footY = outer.minY - neck
let center = CGPoint(x: body.midX, y: body.midY)
let r2 = CGFloat(2).squareRoot()
let across = CGPoint(x: 1 / r2, y: 1 / r2), along = CGPoint(x: 1 / r2, y: -1 / r2)
let bandLength = (outer.height / 2 + 18) * r2
/// A point `d` across the slash (toward the upper right) and `t` along it (toward the lower right) from the center
func at(_ d: CGFloat, _ t: CGFloat) -> CGPoint {
    CGPoint(x: center.x + across.x * d + along.x * t, y: center.y + across.y * d + along.y * t)
}
let halfTurn = CGAffineTransform(translationX: center.x, y: center.y).rotated(by: .pi).translatedBy(x: -center.x, y: -center.y)

/// The bands on both sides: from the slash's edge outward, widening slightly toward its ends
func bands() -> CGPath {
    let p = CGMutablePath()
    for top in [true, false] {
        let s: CGFloat = top ? 1 : -1, d0 = s * slashWidth / 2, t1 = top ? -bandLength : bandLength
        p.move(to: at(d0, 0)); p.addLine(to: at(d0, t1))
        p.addLine(to: at(d0 + s * (bandWidth + bandFlare), t1)); p.addLine(to: at(d0 + s * bandWidth, 0)); p.closeSubpath()
    }
    return p
}

/// Points along a corner at P, from where it leaves the edge (direction u from P) to where it meets the cut (direction w).
/// The curve's curvature ramps up over easeEdge, holds over the arc, and ramps down over easeCut; it is built
/// at radius 1 by integrating its heading, then scaled so it leaves the edge at `size` and lands on the cut line.
func corner(_ P: CGPoint, _ u: CGPoint, _ w: CGPoint, _ c: Corner) -> [CGPoint] {
    let h0 = atan2(-u.y, -u.x), h1 = atan2(w.y, w.x)
    var turn = h1 - h0
    while turn > .pi { turn -= 2 * .pi }
    while turn < -.pi { turn += 2 * .pi }
    let sign: CGFloat = turn < 0 ? -1 : 1, theta = abs(turn)
    let l1 = c.easeEdge, l2 = c.easeCut, arc = theta - (l1 + l2) / 2
    precondition(arc >= 0, "the corner's ramps are too long for its angle")
    let length = l1 + arc + l2, n = 2000, ds = length / CGFloat(n)
    func curvature(_ x: CGFloat) -> CGFloat {
        if x < l1 { return x / l1 }
        if x < l1 + arc { return 1 }
        return max(0, (length - x) / l2)
    }
    var pts = [CGPoint.zero], heading = h0, q = CGPoint.zero
    for i in 0..<n {
        let k = curvature((CGFloat(i) + 0.5) * ds)
        let mid = heading + sign * k * ds / 2
        q = CGPoint(x: q.x + cos(mid) * ds, y: q.y + sin(mid) * ds)
        heading += sign * k * ds
        pts.append(q)
    }
    // Where the unit curve leaves the edge, measured from P, so that its end lies on the cut line
    let cross = { (a: CGPoint, b: CGPoint) in a.x * b.y - a.y * b.x }
    let scale = c.size / (-cross(q, w) / cross(u, w))
    let S = add(P, u, c.size)
    return pts.map { CGPoint(x: S.x + $0.x * scale, y: S.y + $0.y * scale) }
}

/// The bezel's rounded ends at both crossings, and the boxes of the square-cut bezel they replace
func ends() -> (shape: CGPath, boxes: CGPath) {
    let a = at(slashWidth / 2 + bandWidth, 0), b = at(slashWidth / 2 + bandWidth + bandFlare, -bandLength)
    let up = norm(CGPoint(x: b.x - a.x, y: b.y - a.y)), down = CGPoint(x: -up.x, y: -up.y)
    func crossing(_ y: CGFloat) -> CGPoint { add(a, up, (y - a.y) / up.y) }
    let u = CGPoint(x: 1, y: 0), reach: CGFloat = 80
    let po = crossing(outer.maxY), pi = crossing(outer.maxY - bezel)
    let outerPts = corner(po, u, down, acuteCorner)
    let innerPts = Array(corner(pi, u, up, obtuseCorner).reversed())
    let e0 = outerPts.last!, e1 = innerPts.first!
    let line = (1..<200).map { i -> CGPoint in
        let t = CGFloat(i) / 200
        return CGPoint(x: e0.x + (e1.x - e0.x) * t, y: e0.y + (e1.y - e0.y) * t)
    }
    let pts = outerPts + line + innerPts
    // Swell the outline along its normal by endBulge * 64 s^3 (1-s)^3, which meets the ends with zero slope and curvature
    var len: [CGFloat] = [0]
    for i in 1..<pts.count { len.append(len[i - 1] + hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)) }
    let normals: [CGPoint] = pts.indices.map { i in
        let t = norm(CGPoint(x: pts[min(pts.count - 1, i + 1)].x - pts[max(0, i - 1)].x,
                             y: pts[min(pts.count - 1, i + 1)].y - pts[max(0, i - 1)].y))
        return CGPoint(x: -t.y, y: t.x)
    }
    // Outward is away from the bezel, which lies toward +u
    let m = normals[pts.count / 2], flip: CGFloat = m.x * u.x + m.y * u.y > 0 ? -1 : 1
    let shape = CGMutablePath()
    shape.move(to: add(po, u, reach))
    for i in pts.indices {
        let s = len[i] / len.last!, bump = 64 * pow(s, 3) * pow(1 - s, 3)
        shape.addLine(to: add(pts[i], normals[i], flip * endBulge * bump))
    }
    shape.addLine(to: add(pi, u, reach)); shape.closeSubpath()
    let box = CGMutablePath()
    box.move(to: po); box.addLine(to: add(po, u, reach)); box.addLine(to: add(pi, u, reach)); box.addLine(to: pi); box.closeSubpath()
    let shapes = CGMutablePath(), boxes = CGMutablePath()
    var t = halfTurn
    shapes.addPath(shape); shapes.addPath(shape.copy(using: &t)!)
    boxes.addPath(box); boxes.addPath(box.copy(using: &t)!)
    return (shapes, boxes)
}

let ending = ends()
let frame = roundedRect(body, screenRadius).copy(strokingWithWidth: bezel, lineCap: .butt, lineJoin: .round, miterLimit: 1)
let cut = bands().intersection(roundedRect(outer, outerRadius)).union(ending.boxes)
let bezelShape = frame.subtracting(cut).union(ending.shape)

func draw(size: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)

    let plate = roundedRect(CGRect(x: 100, y: 100, width: 824, height: 824), 185)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: plateShadow)
    ctx.setFillColor(plateTop)
    ctx.addPath(plate)
    ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(plate)
    ctx.clip()
    let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [plateTop, plateBottom] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
    ctx.restoreGState()
    ctx.setStrokeColor(plateRim)
    ctx.setLineWidth(2)
    ctx.addPath(plate)
    ctx.strokePath()

    // The stand: a neck from the frame down to a foot with round ends
    ctx.setStrokeColor(ink)
    ctx.setLineWidth(bezel)
    ctx.setLineCap(.butt)
    ctx.move(to: CGPoint(x: 512, y: outer.minY)); ctx.addLine(to: CGPoint(x: 512, y: footY))
    ctx.strokePath()
    ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: 512 - foot / 2, y: footY)); ctx.addLine(to: CGPoint(x: 512 + foot / 2, y: footY))
    ctx.strokePath()

    // The display's whole outline takes the screen's gray, so the cut shows gray, never the plate
    ctx.setFillColor(screen)
    ctx.addPath(roundedRect(outer, outerRadius))
    ctx.fillPath()
    ctx.setFillColor(ink)
    ctx.addPath(bezelShape)
    ctx.fillPath()

    let slash = (outer.height / 2 + slashOvershoot) * r2
    ctx.setStrokeColor(ink)
    ctx.setLineWidth(slashWidth)
    ctx.setLineCap(.round)
    ctx.move(to: at(0, -slash)); ctx.addLine(to: at(0, slash))
    ctx.strokePath()

    NSGraphicsContext.current = nil
    return rep.representation(using: .png, properties: [:])!
}

let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    try draw(size: base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try draw(size: base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", "Resources/AppIcon.icns"]
try iconutil.run()
iconutil.waitUntilExit()
exit(iconutil.terminationStatus)
