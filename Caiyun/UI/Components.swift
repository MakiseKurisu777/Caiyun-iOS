import SwiftUI

struct MetricTile: View {
    let systemImage: String
    let title: String
    let value: String
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.caption.weight(.semibold))
                Text(title)
                    .font(.caption)
                    .lineLimit(1)
            }
            .foregroundStyle(CYTheme.secondaryText)

            Text(value)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            if let detail, !detail.isEmpty {
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(CYTheme.secondaryText)
                    .lineLimit(1)
            }
        }
        .padding(12)
        // 固定最小高度，保证同一行里带副标题与不带副标题的指标砖等高。
        .frame(maxWidth: .infinity, minHeight: 86, alignment: .topLeading)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(value) \(detail ?? "")")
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