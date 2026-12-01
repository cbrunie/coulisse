import SwiftUI
import CoreText

/// Les couleurs d'une app : trois fonds, du plus sombre au plus clair, et sa couleur de marque
/// avec le texte qui se lit dessus.
public struct Palette: Sendable {
    public var base100: Color
    public var base200: Color
    public var base300: Color
    public var brand: Color
    public var brandContent: Color

    public init(base100: Color, base200: Color, base300: Color, brand: Color, brandContent: Color) {
        self.base100 = base100
        self.base200 = base200
        self.base300 = base300
        self.brand = brand
        self.brandContent = brandContent
    }

    /// Le thème sombre de l'app web DroppedNeedle (`frontend/src/app.css`), celui de Platine.
    public static let droppedNeedle = Palette(base100: Color(hex: 0x0D120A), base200: Color(hex: 0x161D12),
                                              base300: Color(hex: 0x1F271B), brand: Color(hex: 0xBBDB9B),
                                              brandContent: Color(hex: 0x0D120A))

    /// Celle de l'app : à choisir au lancement, avant le premier écran.
    /// ponytail: un réglage global posé une fois ; un `Environment` si une app devait changer de palette en route.
    nonisolated(unsafe) public static var current = droppedNeedle
}

public extension Color {
    static var base100: Color { Palette.current.base100 }
    static var base200: Color { Palette.current.base200 }
    static var base300: Color { Palette.current.base300 }
    /// La couleur de marque de l'app : sauge pour Platine.
    static var brand: Color { Palette.current.brand }
    static var brandContent: Color { Palette.current.brandContent }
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
    /// Multiplie les tailles de `display` : une app qui reprend sur Apple TV ses pages de l'iPhone
    /// y met l'échelle de la télé (les polices du système y sont déjà plus grandes).
    nonisolated(unsafe) static var displayScale: CGFloat = 1

    /// Space Grotesk, la police des titres du web (`--font-display`).
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .body,
                        weight: Font.Weight = .bold) -> Font {
        _ = fontsRegistered
        return .custom("Space Grotesk", size: size * displayScale, relativeTo: style).weight(weight)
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
        // La barre latérale nomme déjà la page : le grand titre de tvOS se poserait sur son en-tête.
        .toolbar(.hidden, for: .navigationBar)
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

    public init(text: String, color: Color = .brand) {
        self.text = text
        self.color = color
    }

    public var body: some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color, in: .capsule)
            .foregroundStyle(Palette.current.brandContent)
    }
}

/// Le genre d'écran, pour choisir une mise en page : iPad, Mac et Apple TV ont la place
/// d'une page large (rayons, grilles) là où l'iPhone empile une liste.
public enum Screen {
    #if os(tvOS)
    public static let isWide = true
    #else
    // ponytail: par appareil, pas par largeur de fenêtre ; un iPad en Split View étroit reste « large ».
    // Passer par `horizontalSizeClass` si ça gêne.
    @MainActor public static let isWide = UIDevice.current.userInterfaceIdiom != .phone
    #endif
}

#if !os(tvOS)
public extension Screen {
    /// L'heure et l'île, ou la barre de titre de la fenêtre : la hauteur au-dessus d'un en-tête qui passe
    /// sous la barre de navigation. Au moins 12 pt.
    @MainActor static func windowTop() -> CGFloat {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        return max(windows.first { $0.isKeyWindow }?.safeAreaInsets.top ?? 0, 12)
    }

    /// Le bord des listes à en-tête : plus étroit sur iPad et Mac que celui des pages à rayons.
    @MainActor static var listMargin: CGFloat { isWide ? 24 : 20 }
}
#endif
