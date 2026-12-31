// Renders the app icon: swift Tools/icon.swift [output.png]
import AppKit

let size = 1024
let path = CommandLine.arguments.dropFirst().first ?? "Miles/Assets.xcassets/AppIcon.appiconset/icon.png"
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func context() -> CGContext {
    CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
              bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
}

func fill(_ context: CGContext, top: UInt32, bottom: UInt32, from: CGFloat, to: CGFloat) {
    func color(_ hex: UInt32) -> CGColor {
        CGColor(colorSpace: space, components: [
            CGFloat(hex >> 16 & 0xFF) / 255, CGFloat(hex >> 8 & 0xFF) / 255, CGFloat(hex & 0xFF) / 255, 1,
        ])!
    }
    let gradient = CGGradient(colorsSpace: space, colors: [color(top), color(bottom)] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: from), end: CGPoint(x: 0, y: to),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

/// A point on the runner's body and how thick the body is there. y grows downwards.
struct Joint {
    let x, y, radius: CGFloat

    init(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) {
        (self.x, self.y, self.radius) = (x, y, radius)
    }
}

let head = Joint(652, 240, 66), shoulder = Joint(562, 388, 56), hip = Joint(488, 568, 52)
let limbs = [
    [shoulder, hip],
    [shoulder, Joint(672, 506, 32), Joint(794, 452, 30)],
    [shoulder, Joint(414, 386, 32), Joint(362, 504, 30)],
    [hip, Joint(668, 640, 39), Joint(606, 786, 33)],
    [hip, Joint(410, 732, 39), Joint(238, 816, 33)],
]

/// The outline around two joints, narrowing from one to the other.
func bone(_ a: Joint, _ b: Joint) -> CGPath {
    let angle = atan2(b.y - a.y, b.x - a.x)
    let open = acos((a.radius - b.radius) / hypot(b.x - a.x, b.y - a.y))
    let path = CGMutablePath()
    path.addArc(center: CGPoint(x: a.x, y: a.y), radius: a.radius,
                startAngle: angle + open, endAngle: angle - open + 2 * .pi, clockwise: false)
    path.addArc(center: CGPoint(x: b.x, y: b.y), radius: b.radius,
                startAngle: angle - open, endAngle: angle + open, clockwise: false)
    path.closeSubpath()
    return path
}

let body = CGMutablePath()
body.addEllipse(in: CGRect(x: head.x - head.radius, y: head.y - head.radius,
                           width: head.radius * 2, height: head.radius * 2))
for limb in limbs {
    for (a, b) in zip(limb, limb.dropFirst()) { body.addPath(bone(a, b)) }
}
// Centered, and 600 pixels along its longer side.
let bounds = body.boundingBoxOfPath, scale = 600 / max(bounds.width, bounds.height), middle = CGFloat(size) / 2
var placed = CGAffineTransform(translationX: middle, y: middle)
    .scaledBy(x: scale, y: -scale)
    .translatedBy(x: -bounds.midX, y: -bounds.midY)
let runner = body.copy(using: &placed)!
let frame = runner.boundingBoxOfPath

let icon = context()
fill(icon, top: 0x2C2C2E, bottom: 0x050506, from: CGFloat(size), to: 0)
icon.saveGState()
icon.addPath(runner)
icon.clip()
fill(icon, top: 0xD6FF3F, bottom: 0x30D158, from: frame.maxY, to: frame.minY)
icon.restoreGState()

let png = NSBitmapImageRep(cgImage: icon.makeImage()!).representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: path))
