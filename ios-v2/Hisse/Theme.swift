import SwiftUI

/// Hisse tokens. Dark only; one primary color (lime), applied app-wide via `.tint`.
enum Theme {
    static let background = Color(hex: 0x1C1C1E)
    // Translucent so they sit well on glass (≈ #3A3A3C / #48484A over the page color).
    static let surface2 = Color.white.opacity(0.1)
    static let surface3 = Color.white.opacity(0.18)
    static let subtle = Color(hex: 0xD1D1D6)
    static let faint = Color(hex: 0x8E8E93)
    static let planned = Color(hex: 0x7C7C80)
    static let muted = Color(hex: 0xA1A1A6)
    static let onPrimary = Color(hex: 0x1C1C1E)
    static let lime = Color(hex: 0xC8F53B)
    static let limeMuted = Color(hex: 0x535E31)
    static let cardRadius: CGFloat = 28
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension Font {
    /// Nunito in the web app; SF Rounded is the native match.
    static func display(_ style: Font.TextStyle, _ weight: Font.Weight = .semibold) -> Font { .system(style, design: .rounded, weight: weight) }
    static func display(size: CGFloat, _ weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight, design: .rounded) }
}

// MARK: - Surfaces

/// Content card on Liquid Glass.
struct CardModifier: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: Theme.cardRadius))
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View { modifier(CardModifier(padding: padding)) }

    /// Page background with a soft lime glow, so the glass has something to refract.
    func hisseBackground(_ color: Color = Theme.lime) -> some View {
        background {
            ZStack(alignment: .top) {
                Theme.background
                Ellipse().fill(color.opacity(0.16)).frame(width: 520, height: 360).blur(radius: 90).offset(y: -170)
                // A second, fainter glow lower down, so cards further down the page also have color to refract.
                Ellipse().fill(color.opacity(0.07)).frame(width: 420, height: 420).blur(radius: 110)
                    .frame(maxHeight: .infinity, alignment: .bottom).offset(x: 140, y: -120)
            }
            .ignoresSafeArea()
        }
        .contentMargins(.top, 20, for: .scrollContent) // same breathing room under the bar on every page
        .tint(color)
    }

    /// Full-width bottom action bar on glass, like the web's sticky footer.
    func footerBar<Bar: View>(@ViewBuilder _ bar: () -> Bar) -> some View {
        safeAreaInset(edge: .bottom) {
            GlassEffectContainer(spacing: 8) { HStack(spacing: 8) { bar() } }
                .controlSize(.large)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
    }
}

/// Prominent full-width action (tinted Liquid Glass), dark label for contrast on lime.
struct PrimaryButton: View {
    let title: String
    var systemImage: String?
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label { Text(title) } icon: { if let systemImage { Image(systemName: systemImage) } }
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .foregroundStyle(Theme.onPrimary)
    }
}

// MARK: - Small components

struct ProgressRing: View {
    let value: Double
    var lineWidth: CGFloat = 8
    var body: some View {
        ZStack {
            Circle().stroke(Theme.surface2, lineWidth: lineWidth)
            Circle().trim(from: 0, to: value).stroke(.tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .animation(.smooth, value: value)
        .accessibilityHidden(true)
    }
}

enum SetDotState { case done, active, pending }

/// Numbered set dot: filled when done, tinted ring when active, gray ring otherwise.
struct SetDot: View {
    let number: Int
    let state: SetDotState
    var size: CGFloat = 32
    var body: some View {
        Text("\(number)")
            .font(.footnote.weight(.medium)).monospacedDigit()
            .foregroundStyle(state == .done ? Theme.onPrimary : .white)
            .frame(width: size, height: size)
            .background { if state == .done { Circle().fill(.tint) } }
            .overlay { if state != .done { Circle().strokeBorder(state == .active ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.surface3), lineWidth: 2) } }
    }
}

struct StatCard<Aside: View>: View {
    let label: String
    let value: Text
    var caption: String?
    var large = true
    @ViewBuilder var aside: Aside

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: large ? 6 : 4) {
                Text(label).font(.footnote).foregroundStyle(Theme.muted)
                value.font(.display(size: large ? 26 : 22)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                if let caption { Text(caption).font(.footnote).foregroundStyle(Theme.muted) }
            }
            Spacer(minLength: 0)
            aside
        }
        .frame(maxHeight: .infinity) // same height as its neighbour in the grid row
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

extension StatCard where Aside == EmptyView {
    init(label: String, value: Text, caption: String? = nil, large: Bool = true) {
        self.init(label: label, value: value, caption: caption, large: large) { EmptyView() }
    }
}

/// Round icon button on glass (−, +, chevrons…).
struct GlassIconButton: View {
    let systemImage: String
    let label: String
    var prominent = false
    var size: CGFloat = 44
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage).font(.system(size: size * 0.42, weight: .semibold)).frame(width: size, height: size)
        }
        .buttonBorderShape(.circle)
        .modifier(GlassStyle(prominent: prominent))
        .accessibilityLabel(label)
    }
}

private struct GlassStyle: ViewModifier {
    let prominent: Bool
    func body(content: Content) -> some View {
        if prominent { content.buttonStyle(.glassProminent).foregroundStyle(Theme.onPrimary) } else { content.buttonStyle(.glass).foregroundStyle(.white) }
    }
}

// MARK: - Sections

/// Grouped section: optional header and footer around one glass card.
struct GlassSection<Content: View>: View {
    var title: String?
    var footer: String?
    var padding: CGFloat
    @ViewBuilder var content: Content

    init(_ title: String? = nil, footer: String? = nil, padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footer = footer
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title).font(.subheadline.weight(.medium)).foregroundStyle(Theme.muted).padding(.horizontal, 16)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(alignment: .leading, spacing: 12) { content }.card(padding: padding)
            if let footer { Text(footer).font(.footnote).foregroundStyle(Theme.muted).padding(.horizontal, 16) }
        }
    }
}

struct RowDivider: View {
    var body: some View { Divider().overlay(Theme.surface2) }
}

/// Icon in a small glass-gray disc, at the start of a row.
struct RowIcon: View {
    let symbol: String
    var size: CGFloat = 32
    var body: some View {
        Image(systemName: symbol).font(.system(size: size * 0.5, weight: .medium)).foregroundStyle(.tint)
            .frame(width: size, height: size).background(Theme.surface2, in: .circle)
            .accessibilityHidden(true)
    }
}

/// Tab root chrome: large inline title on the lime background.
extension View {
    func tabRoot(_ title: String) -> some View {
        hisseBackground().navigationTitle(title).toolbarTitleDisplayMode(.inlineLarge)
    }
}
