import SwiftUI

// L'en-tête des pages principales, dessiné dans la page plutôt que par la barre d'iOS, dont on ne
// règle ni la hauteur ni les écarts : le grand titre et ses boutons avec de l'air au-dessus, un champ
// de recherche à la distance voulue. En défilant, il part avec la page et le titre revient, petit,
// au centre de la barre.

/// Le grand titre à gauche et ses boutons à droite, sur une ligne.
public struct PageTitle<Trailing: View>: View {
    let title: String
    @ViewBuilder let trailing: Trailing

    public init(_ title: String, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.title = title
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(title).font(.largeTitle.bold()).lineLimit(1).minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            trailing
        }
    }
}

/// Un bouton rond de l'en-tête, en verre comme ceux de la barre.
public struct HeaderButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    public init(_ symbol: String, label: String, action: @escaping () -> Void) {
        self.symbol = symbol
        self.label = label
        self.action = action
    }

    public var body: some View {
        Button(action: action) { HeaderIcon(symbol) }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
    }
}

/// L'icône ronde en verre d'un bouton ou d'un menu de l'en-tête.
public struct HeaderIcon: View {
    let symbol: String

    public init(_ symbol: String) { self.symbol = symbol }

    public var body: some View {
        Image(systemName: symbol)
            .font(.body.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .glassEffect(.regular.interactive(), in: .circle)
    }
}

/// Un champ de recherche dans la page, comme celui d'iOS.
public struct SearchField: View {
    @Binding var text: String
    let prompt: String
    let submit: () -> Void
    @FocusState private var focused: Bool

    public init(text: Binding<String>, prompt: String, submit: @escaping () -> Void = {}) {
        _text = text
        self.prompt = prompt
        self.submit = submit
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(prompt, text: $text)
                .focused($focused)
                .submitLabel(.search)
                .onSubmit(submit)
                .autocorrectionDisabled()
                #if !os(tvOS)
                .textInputAutocapitalization(.never)
                #endif
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Effacer la recherche")
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .glassEffect(.regular.interactive(), in: .capsule)
    }
}

public extension View {
    /// La page remonte sous la barre de navigation, vide tant que son en-tête se voit : le titre tombe un
    /// peu plus bas que le grand titre d'iOS, sans ligne vide au-dessus. À mettre sur le défilement.
    func underEmptyBar() -> some View {
        #if os(tvOS)
        self
        #else
        contentMargins(.top, -30, for: .scrollContent)
        #endif
    }

    /// Pas de titre dans la barre tant que l'en-tête de la page se voit ; il revient, petit, une fois
    /// dépassé. `after` : la hauteur défilée à partir de laquelle il revient ; par défaut, plus de la
    /// moitié de l'écran (un en-tête d'image).
    func titleAfterHeader(_ title: String, after: CGFloat? = nil) -> some View {
        modifier(TitleAfterHeader(title: title, after: after))
    }
}

private struct TitleAfterHeader: ViewModifier {
    let title: String
    let after: CGFloat?
    @State private var scrolled = false

    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            #if !os(tvOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title).font(.headline).opacity(scrolled ? 1 : 0)
                        .animation(.easeOut(duration: 0.2), value: scrolled)
                }
            }
            // Le flou sous la barre seulement une fois l'en-tête dépassé : en haut, la page reste nette.
            .scrollEdgeEffectHidden(!scrolled, for: .top)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > (after ?? geometry.containerSize.height * 0.55)
            } action: { _, past in
                scrolled = past
            }
            #endif
    }
}
