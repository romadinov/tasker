import AppKit
import ImageIO
import UniformTypeIdentifiers
// Usage: swiftc -O scripts/recolor-icon.swift -o /tmp/recolor && /tmp/recolor <source.png> <out.png> <r1,g1,b1> <r2,g2,b2>
// Lifts the bright card stack off the dark tile of the source and puts it, with a soft shadow, on a
// top→bottom gradient filling the whole canvas (prepare-icon crops and masks the tile afterwards).
// Current icon: /tmp/recolor scripts/icon-source.png out.png 255,204,60 255,128,24, then prepare-icon out.png App/Assets.xcassets/AppIcon.appiconset
let a = CommandLine.arguments
let src = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1]) as CFURL, nil)!, 0, nil)!
func rgb(_ s: String) -> [CGFloat] { s.split(separator: ",").map { CGFloat(Double($0)! / 255) } }
let c1 = rgb(a[3]), c2 = rgb(a[4])
let w = src.width, h = src.height
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let info = CGImageAlphaInfo.premultipliedLast.rawValue
let cards = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: info)!
cards.draw(src, in: CGRect(x: 0, y: 0, width: w, height: h))
let p = cards.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)
func smooth(_ e0: Double, _ e1: Double, _ x: Double) -> Double { let t = min(max((x - e0) / (e1 - e0), 0), 1); return t * t * (3 - 2 * t) }
let inner = Int(Double(w) * 0.13)   // inside the old tile's glowing border
for y in 0..<h { for x in 0..<w {
    let i = (y * w + x) * 4
    let m = Double(max(p[i], p[i+1], p[i+2])) / 255
    // Inside a rounded rectangle, so the old tile's border glow at its rounded corners stays out.
    let rad = Double(w) * 0.16
    let dx = max(0, Double(inner) + rad - Double(x), Double(x) - Double(w - inner) + rad)
    let dy = max(0, Double(inner) + rad - Double(y), Double(y) - Double(h - inner) + rad)
    let inside = x > inner && x < w - inner && y > inner && y < h - inner && (dx * dx + dy * dy) < rad * rad
    let al = inside ? smooth(0.30, 0.52, m) : 0
    for k in 0..<4 { p[i+k] = UInt8(Double(p[i+k]) * al) }   // premultiplied: scale colour and alpha
}}
let cardImg = cards.makeImage()!
let out = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: info)!
let grad = CGGradient(colorsSpace: space, colors: [CGColor(srgbRed: c1[0], green: c1[1], blue: c1[2], alpha: 1),
                                                   CGColor(srgbRed: c2[0], green: c2[1], blue: c2[2], alpha: 1)] as CFArray, locations: [0, 1])!
out.drawLinearGradient(grad, start: CGPoint(x: 0, y: h), end: CGPoint(x: 0, y: 0), options: [])
out.setShadow(offset: CGSize(width: 0, height: -CGFloat(h) * 0.015), blur: CGFloat(h) * 0.04,
              color: CGColor(srgbRed: 0.05, green: 0.05, blue: 0.25, alpha: 0.45))
out.draw(cardImg, in: CGRect(x: 0, y: 0, width: w, height: h))
let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: a[2]) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(d, out.makeImage()!, nil); CGImageDestinationFinalize(d)
