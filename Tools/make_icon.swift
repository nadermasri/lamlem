// Renders the app icon: a page with a folded corner tucked into a pocket.
// Run from the repository root: swift Tools/make_icon.swift
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let space = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32) -> CGColor {
    CGColor(colorSpace: space, components: [
        CGFloat((hex >> 16) & 0xFF) / 255, CGFloat((hex >> 8) & 0xFF) / 255, CGFloat(hex & 0xFF) / 255, 1
    ])!
}

func draw(in c: CGContext) {
    // Coordinates are a 1024 point canvas with the origin at the top left.
    c.addPath(CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                     cornerWidth: 186, cornerHeight: 186, transform: nil))
    c.setFillColor(color(0x3461E0))
    c.fillPath()

    let page = CGMutablePath()
    page.move(to: CGPoint(x: 352, y: 232))
    page.addLine(to: CGPoint(x: 578, y: 232))
    page.addLine(to: CGPoint(x: 690, y: 344))
    page.addLine(to: CGPoint(x: 690, y: 640))
    page.addLine(to: CGPoint(x: 334, y: 640))
    page.addLine(to: CGPoint(x: 334, y: 250))
    page.addQuadCurve(to: CGPoint(x: 352, y: 232), control: CGPoint(x: 334, y: 232))
    page.closeSubpath()
    c.addPath(page)
    c.setFillColor(color(0xFFFFFF))
    c.fillPath()

    let fold = CGMutablePath()
    fold.move(to: CGPoint(x: 578, y: 232))
    fold.addLine(to: CGPoint(x: 690, y: 344))
    fold.addLine(to: CGPoint(x: 604, y: 344))
    fold.addQuadCurve(to: CGPoint(x: 578, y: 318), control: CGPoint(x: 578, y: 344))
    fold.closeSubpath()
    c.addPath(fold)
    c.setFillColor(color(0xB7C8F7))
    c.fillPath()

    c.setFillColor(color(0xB7C8F7))
    for (y, width) in [(398, 232), (458, 180)] {
        c.addPath(CGPath(roundedRect: CGRect(x: 396, y: y, width: width, height: 28),
                         cornerWidth: 14, cornerHeight: 14, transform: nil))
    }
    c.fillPath()

    let pocket = CGMutablePath()
    pocket.move(to: CGPoint(x: 232, y: 530))
    pocket.addLine(to: CGPoint(x: 398, y: 530))
    pocket.addCurve(to: CGPoint(x: 512, y: 604),
                    control1: CGPoint(x: 422, y: 576), control2: CGPoint(x: 462, y: 604))
    pocket.addCurve(to: CGPoint(x: 626, y: 530),
                    control1: CGPoint(x: 562, y: 604), control2: CGPoint(x: 602, y: 576))
    pocket.addLine(to: CGPoint(x: 792, y: 530))
    pocket.addLine(to: CGPoint(x: 792, y: 724))
    pocket.addQuadCurve(to: CGPoint(x: 724, y: 792), control: CGPoint(x: 792, y: 792))
    pocket.addLine(to: CGPoint(x: 300, y: 792))
    pocket.addQuadCurve(to: CGPoint(x: 232, y: 724), control: CGPoint(x: 232, y: 792))
    pocket.closeSubpath()
    c.addPath(pocket)
    c.setFillColor(color(0x8FAAF5))
    c.fillPath()
}

func render(pixels: Int, to url: URL) throws {
    let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let scale = CGFloat(pixels) / 1024
    c.translateBy(x: 0, y: CGFloat(pixels))
    c.scaleBy(x: scale, y: -scale)
    draw(in: c)
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, c.makeImage()!, nil)
    guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
}

let set = URL(fileURLWithPath: "Tuck/Resources/Assets.xcassets/AppIcon.appiconset")
var images: [[String: String]] = []
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(size)x\(size)@\(scale)x.png"
        try render(pixels: size * scale, to: set.appendingPathComponent(name))
        images.append(["idiom": "mac", "size": "\(size)x\(size)", "scale": "\(scale)x", "filename": name])
    }
}
let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
    .write(to: set.appendingPathComponent("Contents.json"))
try render(pixels: 1024, to: URL(fileURLWithPath: "Design/logo.png"))
