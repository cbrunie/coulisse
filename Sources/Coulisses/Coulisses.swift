import SwiftUI
import CoreText

/// Les couleurs du thème sombre de l'app web DroppedNeedle (`frontend/src/app.css`).
public extension Color {
    static let base100 = Color(hex: 0x0D120A)
    static let base200 = Color(hex: 0x161D12)
    static let base300 = Color(hex: 0x1F271B)
    static let sky = Color(hex: 0xAED5F2)
    static let skyContent = Color(hex: 0x071520)
    static let sage = Color(hex: 0xBBDB9B)

    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// La police vit dans le package : on l'enregistre une fois, au premier titre demandé.
private let fontsRegistered: Void = {
    if let url = Bundle.module.url(forResource: "SpaceGrotesk", withExtension: "ttf") {
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}()

public extension Font {
    /// Space Grotesk, la police des titres du web (`--font-display`).
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .body,
                        weight: Font.Weight = .bold) -> Font {
        _ = fontsRegistered
        return .custom("Space Grotesk", size: size, relativeTo: style).weight(weight)
    }
}

public extension UIFont {
    static func display(_ size: CGFloat) -> UIFont {
        _ = fontsRegistered
        let bold = UIFontDescriptor(fontAttributes: [
            .family: "Space Grotesk",
            .traits: [UIFontDescriptor.TraitKey.weight: UIFont.Weight.bold],
        ])
        return UIFont(descriptor: bold, size: size)
    }
}

public extension View {
    /// Le fond vert-noir des pages web, sous les listes comme sous les défilements.
    func pageBackground() -> some View {
        #if os(tvOS)
        background(
            LinearGradient(colors: [.base300, .base100], startPoint: .top, endPoint: .center)
                .ignoresSafeArea()
        )
        #else
        scrollContentBackground(.hidden)
            .background(
                LinearGradient(colors: [.base300, .base100], startPoint: .top, endPoint: .center)
                    .ignoresSafeArea()
            )
        #endif
    }

    /// Une ligne d'ordinaire ; jusqu'à trois en très grand texte (tailles d'accessibilité),
    /// pour qu'un titre reste lisible au lieu de finir en « Quand… ».
    func oneLine() -> some View { modifier(OneLine()) }
}

private struct OneLine: ViewModifier {
    @Environment(\.dynamicTypeSize) private var size
    func body(content: Content) -> some View { content.lineLimit(size.isAccessibilitySize ? 3 : 1) }
}

/// Un titre de rayon en capitales espacées, comme « WHAT'S HOT » sur le web.
public struct ShelfTitle: View {
    let text: String

    public init(_ text: String) { self.text = text }

    public var body: some View {
        Text(text.uppercased())
            .font(.display(12, relativeTo: .caption, weight: .semibold))
            .tracking(2)
            .foregroundStyle(.secondary)
    }
}

/// Une pastille colorée, comme « Recently Added » ou « FLAC ».
public struct Pill: View {
    let text: String
    var color: Color

    public init(text: String, color: Color = .sage) {
        self.text = text
        self.color = color
    }

    public var body: some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color, in: .capsule)
            .foregroundStyle(Color.base100)
    }
}
