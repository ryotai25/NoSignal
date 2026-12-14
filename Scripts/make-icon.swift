// Draws the app icon and writes Resources/AppIcon.icns.
// Usage: swift Scripts/make-icon.swift (run from the repo root)
import AppKit

func draw(size: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    // Draw in a 1024-point space. A macOS icon is an 824-point rounded square in the center
    ctx.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)

    let plate = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                       cornerWidth: 185, cornerHeight: 185, transform: nil)
    ctx.saveGState()
    ctx.addPath(plate)
    ctx.clip()
    let colors = [CGColor(red: 0.20, green: 0.22, blue: 0.26, alpha: 1),
                  CGColor(red: 0.07, green: 0.08, blue: 0.10, alpha: 1)] as CFArray
    let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
    ctx.restoreGState()

    let white = CGColor(red: 1, green: 1, blue: 1, alpha: 0.95)
    ctx.setStrokeColor(white)
    ctx.setFillColor(white)
    ctx.setLineCap(.round)

    // Cut the slash's path out of the display, then draw the display and the slash
    let slashFrom = CGPoint(x: 296, y: 744), slashTo = CGPoint(x: 728, y: 312)
    ctx.saveGState()
    let gap = CGMutablePath()
    gap.addRect(CGRect(x: 0, y: 0, width: 1024, height: 1024))
    let band = CGMutablePath()
    band.move(to: slashFrom)
    band.addLine(to: slashTo)
    gap.addPath(band.copy(strokingWithWidth: 120, lineCap: .round, lineJoin: .round, miterLimit: 1))
    ctx.addPath(gap)
    ctx.clip(using: .evenOdd)
    ctx.setLineWidth(40)
    ctx.addPath(CGPath(roundedRect: CGRect(x: 262, y: 400, width: 500, height: 330),
                       cornerWidth: 44, cornerHeight: 44, transform: nil))
    ctx.strokePath()
    ctx.move(to: CGPoint(x: 402, y: 304))
    ctx.addLine(to: CGPoint(x: 622, y: 304))
    ctx.strokePath()
    // The translucent white darkens where strokes overlap, so the stand fills only the gap
    ctx.setLineCap(.butt)
    ctx.move(to: CGPoint(x: 512, y: 380))
    ctx.addLine(to: CGPoint(x: 512, y: 324))
    ctx.strokePath()
    ctx.setLineCap(.round)
    ctx.restoreGState()

    ctx.setLineWidth(40)
    ctx.move(to: slashFrom)
    ctx.addLine(to: slashTo)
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
