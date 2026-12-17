import SwiftUI

struct MetricTile: View {
    let systemImage: String
    let title: String
    let value: String
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 3) {
                Image(systemName: systemImage)
                    .font(.system(size: 9.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 10.5, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(CYTheme.secondaryText)

            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            if let detail, !detail.isEmpty {
                Text(detail)
                    .font(.system(size: 9.5))
                    .foregroundStyle(CYTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, minHeight: 58, maxHeight: 58, alignment: .topLeading)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(value) \(detail ?? "")")
    }
}

/// 详情页使用的视觉指标卡：图标徽章 + 主数值 + 可选进度条/副标题，避免表格化的纯文字堆叠。
struct DetailMetricCard: View {
    let systemImage: String
    let title: String
    let value: String
    var detail: String? = nil
    var tint: Color = CYTheme.accent
    var progress: Double? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                IconBadge(systemImage: systemImage, tint: tint, size: 24)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(CYTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Text(value)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.68)

            if let progress {
                ValueBar(value: progress, tint: tint)
            } else {
                Color.clear.frame(height: 5)
            }

            if let detail, !detail.isEmpty {
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(CYTheme.secondaryText)
                    .lineLimit(2, reservesSpace: true)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Color.clear.frame(height: 26)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 122, alignment: .topLeading)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(value) \(detail ?? "")")
    }
}

struct IconBadge: View {
    let systemImage: String
    var tint: Color = CYTheme.accent
    var size: CGFloat = 26

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.14), in: Circle())
            .accessibilityHidden(true)
    }
}

struct ValueBar: View {
    let value: Double
    var tint: Color = CYTheme.accent

    var body: some View {
        GeometryReader { geo in
            let clamped = min(max(value.isFinite ? value : 0, 0), 1)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(tint)
                    .frame(width: max(geo.size.width * CGFloat(clamped), clamped > 0 ? 4 : 0))
            }
        }
        .frame(height: 5)
        .accessibilityHidden(true)
    }
}

/// 风向罗盘：箭头指向风的去向，中心标注方位。
struct WindCompassView: View {
    let direction: Double?
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.10), lineWidth: 1)
            Circle()
                .fill(CYTheme.accent.opacity(0.10))
                .frame(width: size * 0.62, height: size * 0.62)
            Image(systemName: "location.north.fill")
                .font(.system(size: size * 0.34, weight: .semibold))
                .foregroundStyle(CYTheme.accent)
                .rotationEffect(.degrees((direction ?? 0) + 180))
            Text("N")
                .font(.system(size: max(size * 0.17, 7), weight: .bold))
                .foregroundStyle(CYTheme.tertiaryText)
                .offset(y: -size * 0.39)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct SmallInfoCell: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(CYTheme.secondaryText)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct ErrorBanner: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.footnote)
                .foregroundStyle(CYTheme.secondaryText)
                .lineLimit(2)
            Spacer(minLength: 4)
            Button("重试", action: retry)
                .font(.footnote.weight(.semibold))
        }
        .padding(12)
        .background(Color.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct LoadingPlaceholder: View {
    var body: some View {
        VStack(spacing: 14) {
            ProgressView()
                .controlSize(.large)
            Text("正在获取天气…")
                .font(.subheadline)
                .foregroundStyle(CYTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 140)
    }
}

struct ErrorStateView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "cloud.slash")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(CYTheme.secondaryText)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(CYTheme.secondaryText)
                .multilineTextAlignment(.center)
            Button(action: retry) {
                Text("重新加载")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 32)
        .padding(.top, 120)
    }
}

struct FooterBlock: View {
    let updated: Date?

    var body: some View {
        Text("数据来源：彩云天气 · 更新于 \(CYFormat.clock(updated))")
            .font(.caption2)
            .foregroundStyle(CYTheme.tertiaryText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
    }
}