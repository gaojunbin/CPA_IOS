import Foundation
import SwiftUI

extension Color {
    static var cpaSystemBackground: Color {
        #if os(iOS)
        Color(uiColor: .systemBackground)
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }

    static var cpaSecondaryBackground: Color {
        #if os(iOS)
        Color(uiColor: .secondarySystemBackground)
        #else
        Color(nsColor: .underPageBackgroundColor)
        #endif
    }
}

/// Shared corner-radius scale so every surface uses the same soft, continuous curve.
enum CPALayout {
    /// Primary elevated cards (sections, rows, metric tiles).
    static let cardRadius: CGFloat = 20
    /// Nested rows, callouts and tinted insets within a card.
    static let innerRadius: CGFloat = 14
    /// Text-input surfaces.
    static let fieldRadius: CGFloat = 14
    /// Small square provider/icon chips.
    static let chipRadius: CGFloat = 11
}

extension View {
    /// Primary elevated surface: translucent material, soft continuous corners,
    /// a hairline border for definition, and a restrained drop shadow for depth.
    func cpaCard(cornerRadius: CGFloat = CPALayout.cardRadius) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return self
            .background(.regularMaterial, in: shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5))
            .shadow(color: Color.black.opacity(0.05), radius: 9, x: 0, y: 4)
    }

    /// Tinted inset surface for nested rows, banners and callouts inside a card.
    func cpaInset(_ fill: Color, cornerRadius: CGFloat = CPALayout.innerRadius) -> some View {
        background(fill, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    /// Text-input surface that adapts to light/dark like a system field.
    func cpaFieldSurface(cornerRadius: CGFloat = CPALayout.fieldRadius) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return self
            .background(.background, in: shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.5))
    }
}

extension Color {
    /// Supporting text on tinted insets, where the hierarchical `.secondary` style can fade into the fill.
    static let cpaInsetSupporting = Color.primary.opacity(0.7)
}

/// A warning or error whose text keeps full contrast; only the icon carries the status color.
struct StatusMessageLabel: View {
    let text: String
    let systemImage: String
    let tint: Color

    var body: some View {
        Label {
            Text(text).foregroundStyle(Color.primary)
        } icon: {
            Image(systemName: systemImage).foregroundStyle(tint)
        }
    }
}

/// Lets a host name wrap after its dots, so large text does not hyphenate it.
func wrappableHost(_ host: String) -> String {
    host.replacingOccurrences(of: ".", with: ".\u{200B}")
}

/// A row that becomes a leading-aligned column at accessibility text sizes.
struct AdaptiveStack<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var alignment: VerticalAlignment = .center
    var spacing: CGFloat?
    @ViewBuilder let content: Content

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: spacing) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: alignment, spacing: spacing) { content }
        }
    }
}

private struct StandardSizeLineLimit: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let limit: Int

    func body(content: Content) -> some View {
        content.lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : limit)
    }
}

extension View {
    /// Limits lines at standard text sizes and lets text wrap freely at accessibility sizes.
    func standardSizeLineLimit(_ limit: Int) -> some View {
        modifier(StandardSizeLineLimit(limit: limit))
    }

    /// Keeps a decorative icon inside its fixed-size chip at accessibility text sizes.
    func fixedChipIcon() -> some View {
        dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

extension View {
    @ViewBuilder
    func onScenePhaseChange(
        _ phase: ScenePhase,
        perform action: @escaping (ScenePhase) -> Void
    ) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            onChange(of: phase) { _, newPhase in
                action(newPhase)
            }
        } else {
            onChange(of: phase) { newPhase in
                action(newPhase)
            }
        }
    }
}

extension CPAStatusKind {
    var tint: Color {
        switch self {
        case .all:
            return .teal
        case .available:
            return .green
        case .cooling:
            return .orange
        case .pending:
            return .blue
        case .error:
            return .red
        case .disabled:
            return .gray
        case .unknown:
            return .secondary
        }
    }
}

func providerIcon(_ provider: String) -> String {
    if provider == "all" {
        return "circle.grid.2x2"
    }
    return ProviderCatalog.info(for: provider).symbolName
}

func providerTint(_ provider: String) -> Color {
    if provider == "all" {
        return .secondary
    }
    return providerAccentColor(ProviderCatalog.info(for: provider).accentName)
}

private func providerAccentColor(_ accentName: String) -> Color {
    switch accentName {
    case "teal":
        return .teal
    case "mint":
        return .mint
    case "orange":
        return .orange
    case "blue":
        return .blue
    case "indigo":
        return .indigo
    case "purple":
        return .purple
    case "gray":
        return .gray
    case "pink":
        return .pink
    case "green":
        return .green
    case "red":
        return .red
    default:
        return .secondary
    }
}

func percent(_ value: Double) -> String {
    guard value.isFinite else {
        return "0%"
    }
    let formatter = NumberFormatter()
    formatter.numberStyle = .percent
    formatter.maximumFractionDigits = 0
    return formatter.string(from: NSNumber(value: value)) ?? "0%"
}

func quotaTint(_ percent: Double?, isUsable: Bool? = nil) -> Color {
    if isUsable == false {
        return .red
    }
    guard let percent, percent.isFinite else {
        return .secondary
    }
    if percent <= 15 {
        return .red
    }
    if percent <= 35 {
        return .orange
    }
    return .green
}

func quotaResetText(_ window: QuotaWindow) -> String? {
    if let detail = normalizedQuotaResetDetail(window.detailText) {
        return detail
    }
    if let seconds = window.resetAfterSeconds {
        return normalizedQuotaResetDetail(displayDuration(seconds: seconds))
    }
    if let resetAt = window.resetAt {
        let remaining = resetAt.timeIntervalSinceNow
        return remaining > 0 ? displayDuration(seconds: remaining) : "现在"
    }
    return nil
}

private func normalizedQuotaResetDetail(_ value: String?) -> String? {
    let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    guard !trimmed.isEmpty else {
        return nil
    }
    let normalized = trimmed.lowercased()
    guard normalized != "-" && normalized != "--" && normalized != "unknown" && normalized != "none" else {
        return nil
    }
    return trimmed
}

struct QuotaWindowMetadataLabels: View {
    let window: QuotaWindow
    let font: Font

    var body: some View {
        if hasMetadata {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    labels
                }

                VStack(alignment: .leading, spacing: 4) {
                    labels
                }
            }
            .font(font)
            .foregroundStyle(.secondary)
            .standardSizeLineLimit(1)
            .minimumScaleFactor(0.75)
        }
    }

    private var hasMetadata: Bool {
        let hasAmount = window.amountText?.isEmpty == false
        let hasReset = resetText?.isEmpty == false
        return hasAmount || hasReset
    }

    private var resetText: String? {
        quotaResetText(window)
    }

    @ViewBuilder
    private var labels: some View {
        if let amountText = window.amountText, !amountText.isEmpty {
            Label(amountText, systemImage: "number")
        }
        if let resetText, !resetText.isEmpty {
            Label(resetText, systemImage: "clock")
        }
    }
}

func shortTime(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm"
    return formatter.string(from: date)
}

func absoluteTime(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .short
    return formatter.string(from: date)
}

func relativeTime(_ date: Date) -> String {
    let formatter = RelativeDateTimeFormatter()
    formatter.unitsStyle = .short
    return formatter.localizedString(for: date, relativeTo: Date())
}

func compactNumber(_ value: Double?) -> String {
    guard let value else {
        return "-"
    }
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.maximumFractionDigits = value >= 100 ? 0 : 2
    return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
}

func creditsLine(_ credits: AntigravityCredits) -> String {
    let amount = compactNumber(credits.creditAmount)
    let minimum = compactNumber(credits.minCreditAmount)
    let state = credits.available ? "可用" : "不足"
    if let tier = credits.paidTierID, !tier.isEmpty {
        return "\(state) · \(amount) / \(minimum) · \(tier)"
    }
    return "\(state) · \(amount) / \(minimum)"
}

func modelCapabilitySummary(_ model: CPAModelDefinition) -> String? {
    var parts: [String] = []
    if let contextLength = model.contextLength, contextLength > 0 {
        parts.append("\(compactTokenCount(contextLength)) 上下文")
    }
    if let outputLimit = model.maxCompletionTokens, outputLimit > 0 {
        parts.append("\(compactTokenCount(outputLimit)) 输出")
    }
    if model.thinking != nil {
        parts.append("思考")
    }

    let modalities = Set(
        (model.supportedInputModalities + model.supportedOutputModalities)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    )
    var media: [String] = []
    if modalities.contains(where: { $0 == "image" || $0 == "images" || $0 == "vision" }) {
        media.append("图像")
    }
    if modalities.contains(where: { $0 == "audio" || $0 == "speech" }) {
        media.append("音频")
    }
    if modalities.contains("video") {
        media.append("视频")
    }
    if model.supportsWebSearch == true {
        media.append("Web")
    }
    if !media.isEmpty {
        parts.append(media.joined(separator: "/"))
    }
    return parts.isEmpty ? nil : parts.joined(separator: " · ")
}

func compactTokenCount(_ value: Int) -> String {
    if value > 0, value & (value - 1) == 0 {
        if value >= 1_048_576 {
            return "\(value / 1_048_576)M"
        }
        if value >= 1_024 {
            return "\(value / 1_024)K"
        }
    }
    let units: [(threshold: Double, suffix: String)] = [
        (1_000_000, "M"),
        (1_000, "K")
    ]
    let numericValue = Double(value)
    for unit in units where numericValue >= unit.threshold {
        let scaled = numericValue / unit.threshold
        let rounded = scaled.rounded()
        if abs(scaled - rounded) < 0.05 || scaled >= 10 {
            return "\(Int(rounded))\(unit.suffix)"
        }
        return String(format: "%.1f%@", scaled, unit.suffix)
            .replacingOccurrences(of: ".0", with: "")
    }
    return "\(value)"
}

func routingStrategyText(_ raw: String) -> String {
    switch raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
    case "fill-first": return "优先填充"
    case "weighted-round-robin": return "加权轮询"
    case "round-robin": return "轮询"
    default: return raw.isEmpty ? "未知策略" : raw
    }
}
