import AppKit
import CoreGraphics

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
let size = 1024

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: size,
    pixelsHigh: size,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
), let context = NSGraphicsContext(bitmapImageRep: rep) else {
    fputs("无法创建位图上下文\n", stderr)
    exit(1)
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context
let cg = context.cgContext

// 白底
cg.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
cg.fill(CGRect(x: 0, y: 0, width: size, height: size))

// 浅蓝圆形底
let haloRect = CGRect(x: 152, y: 152, width: 720, height: 720)
let haloColors = [
    CGColor(red: 0.90, green: 0.95, blue: 1.00, alpha: 1),
    CGColor(red: 0.985, green: 0.992, blue: 1.0, alpha: 1)
] as CFArray
let haloLocations: [CGFloat] = [0, 1]
if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: haloColors, locations: haloLocations) {
    cg.saveGState()
    cg.addEllipse(in: haloRect)
    cg.clip()
    cg.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 152), end: CGPoint(x: 512, y: 872), options: [])
    cg.restoreGState()
}

// 太阳
let sunCenter = CGPoint(x: 420, y: 610)
let sunRadius: CGFloat = 150
cg.saveGState()
cg.setShadow(offset: CGSize(width: 0, height: -14), blur: 40, color: CGColor(red: 1, green: 0.72, blue: 0.28, alpha: 0.25))
cg.setFillColor(CGColor(red: 1.0, green: 0.74, blue: 0.28, alpha: 1))
cg.fillEllipse(in: CGRect(x: sunCenter.x - sunRadius, y: sunCenter.y - sunRadius, width: sunRadius * 2, height: sunRadius * 2))
cg.restoreGState()
cg.setFillColor(CGColor(red: 1.0, green: 0.84, blue: 0.44, alpha: 1))
cg.fillEllipse(in: CGRect(x: sunCenter.x - 108, y: sunCenter.y - 108, width: 216, height: 216))

// 云
let cloud = CGMutablePath()
cloud.addRoundedRect(in: CGRect(x: 330, y: 330, width: 380, height: 190), cornerWidth: 95, cornerHeight: 95)
cloud.addEllipse(in: CGRect(x: 400, y: 420, width: 190, height: 190))
cloud.addEllipse(in: CGRect(x: 540, y: 390, width: 150, height: 150))

cg.saveGState()
cg.setShadow(offset: CGSize(width: 0, height: -18), blur: 48, color: CGColor(red: 0.10, green: 0.30, blue: 0.85, alpha: 0.22))
cg.addPath(cloud)
cg.setFillColor(CGColor(red: 0.20, green: 0.46, blue: 0.98, alpha: 1))
cg.fillPath()
cg.restoreGState()

let cloudColors = [
    CGColor(red: 0.33, green: 0.62, blue: 1.00, alpha: 1),
    CGColor(red: 0.13, green: 0.40, blue: 0.95, alpha: 1)
] as CFArray
let cloudLocations: [CGFloat] = [0, 1]
if let cloudGradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cloudColors, locations: cloudLocations) {
    cg.saveGState()
    cg.addPath(cloud)
    cg.clip()
    cg.drawLinearGradient(cloudGradient, start: CGPoint(x: 512, y: 560), end: CGPoint(x: 512, y: 320), options: [])
    cg.restoreGState()
}

// 云上柔和高光
cg.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.22))
cg.fillEllipse(in: CGRect(x: 430, y: 456, width: 110, height: 110))

NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else {
    fputs("PNG 编码失败\n", stderr)
    exit(1)
}
do {
    let url = URL(fileURLWithPath: outputPath)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try png.write(to: url)
    print("AppIcon generated: \(outputPath) (\(png.count) bytes)")
} catch {
    fputs("写入图标失败: \(error)\n", stderr)
    exit(1)
}