import SwiftUI
import UIKit

// Apple 风格的自绘天气图标：全部用矢量图形在 100×100 设计稿内绘制，再按需缩放。
// 太阳 / 月亮 / 云 / 雨 / 雪 / 雾 / 霾 / 风 / 冰雹各有独立图层与渐变，深浅色自适应。

private enum WIPalette {
    static func dynamic(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> Color {
        Color(uiColor: UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }

    static let sunTop = Color(red: 1.0, green: 0.85, blue: 0.30)
    static let sunBottom = Color(red: 1.0, green: 0.62, blue: 0.10)
    static let sunRay = Color(red: 1.0, green: 0.74, blue: 0.16)
    static let sunGlow = Color(red: 1.0, green: 0.78, blue: 0.20)

    static let moonTop = Color(red: 1.0, green: 0.93, blue: 0.68)
    static let moonBottom = Color(red: 0.95, green: 0.76, blue: 0.36)
    static let moonStar = Color(red: 0.98, green: 0.82, blue: 0.45)

    static let cloudTop = dynamic(light: (0.93, 0.94, 0.96), dark: (0.72, 0.75, 0.80))
    static let cloudBottom = dynamic(light: (0.76, 0.79, 0.84), dark: (0.48, 0.51, 0.57))

    static let rain = Color(red: 0.25, green: 0.57, blue: 1.0)
    static let snow = Color(red: 0.42, green: 0.72, blue: 1.0)
    static let bolt = Color(red: 1.0, green: 0.80, blue: 0.14)
    static let hail = Color(red: 0.50, green: 0.74, blue: 0.96)
    static let haze = dynamic(light: (0.72, 0.64, 0.53), dark: (0.78, 0.70, 0.58))
    static let hazeHeavy = dynamic(light: (0.60, 0.53, 0.44), dark: (0.68, 0.60, 0.50))
    static let sand = dynamic(light: (0.82, 0.68, 0.42), dark: (0.86, 0.72, 0.46))
    static let fog = dynamic(light: (0.62, 0.66, 0.72), dark: (0.58, 0.62, 0.68))
    static let wind = Color(red: 0.45, green: 0.70, blue: 0.82)
}

private struct WISun: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(WIPalette.sunGlow.opacity(0.28))
                .frame(width: 84, height: 84)
                .blur(radius: 8)
            ForEach(0..<8, id: \.self) { index in
                Capsule()
                    .fill(WIPalette.sunRay)
                    .frame(width: 7, height: 13)
                    .offset(y: -35.5)
                    .rotationEffect(.degrees(Double(index) * 45))
            }
            Circle()
                .fill(
                    LinearGradient(
                        colors: [WIPalette.sunTop, WIPalette.sunBottom],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 44, height: 44)
        }
        .frame(width: 90, height: 90)
    }
}

private struct WICrescent: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let c1 = CGPoint(x: w * 0.47, y: h * 0.53)
        let r1 = min(w, h) * 0.28
        let c2 = CGPoint(x: c1.x + w * 0.135, y: c1.y - h * 0.115)
        let r2 = r1 * 0.89
        let dx = c2.x - c1.x
        let dy = c2.y - c1.y
        let d = sqrt(dx * dx + dy * dy)
        guard d > abs(r1 - r2), d < r1 + r2 else { return Path(ellipseIn: rect) }
        let a = (r1 * r1 - r2 * r2 + d * d) / (2 * d)
        let hh = sqrt(max(r1 * r1 - a * a, 0))
        let theta = atan2(dy, dx)
        let phi = atan2(hh, a)
        let psi = atan2(hh, d - a)

        // 采样成折线，避免依赖 addArc 的顺时针方向约定。
        func sample(_ center: CGPoint, _ radius: CGFloat, _ from: CGFloat, _ to: CGFloat, into path: inout Path) {
            let steps = max(Int(abs(to - from) / (.pi / 48)), 2)
            for step in 0...steps {
                let angle = from + (to - from) * CGFloat(step) / CGFloat(steps)
                let point = CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
                if step == 0 && path.isEmpty {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
        }

        var path = Path()
        // 外圆：背离 c2 的优弧（θ+φ → θ+2π−φ）；内圆：朝向 c1 的劣弧（θ−π+ψ → θ−π−ψ）。
        sample(c1, r1, theta + phi, theta + 2 * .pi - phi, into: &path)
        sample(c2, r2, theta - .pi + psi, theta - .pi - psi, into: &path)
        path.closeSubpath()
        return path
    }
}

private struct WIMoon: View {
    var body: some View {
        ZStack {
            WICrescent()
                .fill(
                    LinearGradient(
                        colors: [WIPalette.moonTop, WIPalette.moonBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 64, height: 64)
            Circle()
                .fill(WIPalette.moonStar)
                .frame(width: 5, height: 5)
                .position(x: 62, y: 14)
            Circle()
                .fill(WIPalette.moonStar)
                .frame(width: 3.5, height: 3.5)
                .position(x: 71, y: 33)
        }
        .frame(width: 80, height: 80)
    }
}

/// 云的轮廓：三个基础图形叠成并集，用作渐变的遮罩，避免重叠子路径出现镂空。
private struct WICloudSilhouette: View {
    var body: some View {
        ZStack {
            Capsule()
                .frame(width: 80, height: 28)
                .offset(y: 14)
            Circle()
                .frame(width: 31, height: 31)
                .offset(x: -17, y: 1)
            Circle()
                .frame(width: 38, height: 38)
                .offset(x: 6, y: -9)
        }
        .frame(width: 80, height: 56)
    }
}

private struct WICloud: View {
    var body: some View {
        WICloudSilhouette()
            .overlay(
                LinearGradient(
                    colors: [WIPalette.cloudTop, WIPalette.cloudBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .mask(WICloudSilhouette())
            .shadow(color: Color.black.opacity(0.12), radius: 2, x: 0, y: 2)
    }
}

private struct WIBolt: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let points: [(CGFloat, CGFloat)] = [
            (0.58, 0.0), (0.08, 0.56), (0.44, 0.56), (0.26, 1.0), (0.92, 0.40), (0.54, 0.40), (0.74, 0.0)
        ]
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: CGPoint(x: w * first.0, y: h * first.1))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: w * point.0, y: h * point.1))
        }
        path.closeSubpath()
        return path
    }
}

private struct WIWind: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let r = w * 0.10
        var path = Path()
        path.move(to: CGPoint(x: w * 0.14, y: h * 0.38))
        path.addLine(to: CGPoint(x: w * 0.60, y: h * 0.38))
        path.addArc(center: CGPoint(x: w * 0.60, y: h * 0.28), radius: r, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: false)

        path.move(to: CGPoint(x: w * 0.22, y: h * 0.54))
        path.addLine(to: CGPoint(x: w * 0.76, y: h * 0.54))
        path.addArc(center: CGPoint(x: w * 0.76, y: h * 0.44), radius: r, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: false)

        path.move(to: CGPoint(x: w * 0.14, y: h * 0.70))
        path.addLine(to: CGPoint(x: w * 0.46, y: h * 0.70))
        path.addArc(center: CGPoint(x: w * 0.46, y: h * 0.80), radius: r, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
        return path
    }
}

/// 横向圆角条：霾 / 雾 / 沙尘用。
private struct WIBars: View {
    let widths: [CGFloat]
    let color: Color
    var thickness: CGFloat = 6
    var spacing: CGFloat = 11
    var centerY: CGFloat = 68

    var body: some View {
        ForEach(Array(widths.enumerated()), id: \.offset) { index, width in
            Capsule()
                .fill(color)
                .frame(width: width, height: thickness)
                .position(x: 50, y: centerY + CGFloat(index) * spacing)
        }
    }
}

/// 斜向雨滴。
private struct WIDrops: View {
    let xs: [CGFloat]
    let length: CGFloat
    let centerY: CGFloat

    var body: some View {
        ForEach(Array(xs.enumerated()), id: \.offset) { _, x in
            Capsule()
                .fill(WIPalette.rain)
                .frame(width: 6.5, height: length)
                .rotationEffect(.degrees(18))
                .position(x: x, y: centerY)
        }
    }
}

/// 雪花 / 冰粒：带一点高光的小圆点。
private struct WIFlakes: View {
    let points: [CGPoint]
    let diameter: CGFloat
    let color: Color

    var body: some View {
        ForEach(Array(points.enumerated()), id: \.offset) { _, point in
            Circle()
                .fill(color)
                .frame(width: diameter, height: diameter)
                .position(point)
        }
    }
}

struct WeatherIcon: View {
    let code: String?
    var isNight: Bool = false
    var size: CGFloat = 28

    private enum Kind {
        case clearDay, clearNight, partlyCloudyDay, partlyCloudyNight, cloudy
        case haze(Int), dust, sand
        case rain(Int), storm
        case snow(Int), blizzard
        case fog, wind, hail
    }

    private var kind: Kind {
        switch code ?? "" {
        case "CLEAR_DAY": return .clearDay
        case "CLEAR_NIGHT": return .clearNight
        case "PARTLY_CLOUDY_DAY": return .partlyCloudyDay
        case "PARTLY_CLOUDY_NIGHT": return .partlyCloudyNight
        case "CLOUDY": return .cloudy
        case "LIGHT_HAZE": return .haze(1)
        case "MODERATE_HAZE": return .haze(2)
        case "HEAVY_HAZE": return .haze(3)
        case "LIGHT_RAIN": return .rain(1)
        case "MODERATE_RAIN": return .rain(2)
        case "HEAVY_RAIN": return .rain(3)
        case "STORM_RAIN": return .storm
        case "FOG": return .fog
        case "LIGHT_SNOW": return .snow(1)
        case "MODERATE_SNOW": return .snow(2)
        case "HEAVY_SNOW": return .snow(3)
        case "STORM_SNOW": return .blizzard
        case "DUST": return .dust
        case "SAND": return .sand
        case "WIND": return .wind
        case "HAIL": return .hail
        default: return .cloudy
        }
    }

    var body: some View {
        ZStack {
            glyph
        }
        .frame(width: 100, height: 100)
        .scaleEffect(size / 100)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var glyph: some View {
        switch kind {
        case .clearDay:
            WISun()
                .position(x: 50, y: 50)
        case .clearNight:
            WIMoon()
                .position(x: 50, y: 50)
        case .partlyCloudyDay:
            WISun()
                .scaleEffect(0.64)
                .position(x: 35, y: 33)
            WICloud()
                .position(x: 56, y: 63)
        case .partlyCloudyNight:
            WIMoon()
                .scaleEffect(0.74)
                .position(x: 36, y: 33)
            WICloud()
                .position(x: 56, y: 63)
        case .cloudy:
            WICloud()
                .scaleEffect(0.76)
                .opacity(0.72)
                .position(x: 62, y: 36)
            WICloud()
                .position(x: 49, y: 58)
        case .haze(let level):
            if isNight {
                WIMoon()
                    .scaleEffect(0.66)
                    .position(x: 50, y: 32)
            } else {
                WISun()
                    .scaleEffect(0.58)
                    .position(x: 50, y: 32)
            }
            if level >= 3 {
                WIBars(widths: [74, 58, 42], color: WIPalette.hazeHeavy, thickness: 7)
            } else {
                WIBars(widths: level == 1 ? [70, 52] : [74, 58, 42], color: WIPalette.haze)
            }
        case .dust:
            WISun()
                .scaleEffect(0.58)
                .opacity(0.75)
                .position(x: 50, y: 32)
            WIBars(widths: [74, 58, 42], color: WIPalette.sand)
        case .sand:
            WISun()
                .scaleEffect(0.58)
                .opacity(0.55)
                .position(x: 50, y: 32)
            WIBars(widths: [76, 60, 76, 46], color: WIPalette.sand, thickness: 7, spacing: 10, centerY: 66)
        case .rain(let level):
            WICloud()
                .position(x: 50, y: 35)
            switch level {
            case 1:
                WIDrops(xs: [40, 59], length: 14, centerY: 78)
            case 2:
                WIDrops(xs: [33, 50, 67], length: 15, centerY: 78)
            default:
                WIDrops(xs: [29, 43, 57, 71], length: 20, centerY: 80)
            }
        case .storm:
            WICloud()
                .position(x: 50, y: 34)
            WIDrops(xs: [27, 73], length: 14, centerY: 78)
            WIBolt()
                .fill(WIPalette.bolt)
                .frame(width: 20, height: 30)
                .position(x: 50, y: 78)
        case .snow(let level):
            WICloud()
                .position(x: 50, y: 35)
            switch level {
            case 1:
                WIFlakes(points: [CGPoint(x: 39, y: 78), CGPoint(x: 60, y: 78)], diameter: 9, color: WIPalette.snow)
            case 2:
                WIFlakes(points: [CGPoint(x: 33, y: 77), CGPoint(x: 50, y: 83), CGPoint(x: 67, y: 77)], diameter: 9, color: WIPalette.snow)
            default:
                WIFlakes(
                    points: [CGPoint(x: 28, y: 75), CGPoint(x: 43, y: 84), CGPoint(x: 58, y: 75), CGPoint(x: 73, y: 84)],
                    diameter: 9,
                    color: WIPalette.snow
                )
            }
        case .blizzard:
            WICloud()
                .position(x: 50, y: 35)
            WIFlakes(
                points: [
                    CGPoint(x: 26, y: 74), CGPoint(x: 38, y: 84), CGPoint(x: 50, y: 74),
                    CGPoint(x: 62, y: 84), CGPoint(x: 74, y: 74)
                ],
                diameter: 8,
                color: WIPalette.snow
            )
        case .fog:
            WICloud()
                .scaleEffect(0.92)
                .position(x: 50, y: 33)
            WIBars(widths: [72, 54, 36], color: WIPalette.fog, centerY: 70)
        case .wind:
            WIWind()
                .stroke(WIPalette.wind, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                .frame(width: 100, height: 100)
        case .hail:
            WICloud()
                .position(x: 50, y: 35)
            WIFlakes(
                points: [CGPoint(x: 33, y: 78), CGPoint(x: 50, y: 85), CGPoint(x: 67, y: 78)],
                diameter: 11,
                color: WIPalette.hail
            )
        }
    }
}

extension SkyconStyle {
    static func isNightHour(_ hour: Int) -> Bool {
        hour >= 18 || hour < 6
    }

    /// 逐小时数据没有夜间霾 / 夜间雾的独立编码，这里按时间判断是否用月亮。
    static func isNight(datetime: String) -> Bool {
        guard let separator = datetime.firstIndex(of: "T") else { return false }
        let tail = datetime[datetime.index(after: separator)...]
        guard tail.count >= 2, let hour = Int(tail.prefix(2)) else { return false }
        return isNightHour(hour)
    }

    static func isNightNow() -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CYFormat.shanghai
        return isNightHour(calendar.component(.hour, from: Date()))
    }
}
