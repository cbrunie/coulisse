import SwiftUI

// Les commandes des listes : l'en-tête qui se replie, le tri, les puces de filtre, les pilules et
// ronds de verre. Partagées par Projecteur et Platine.

#if !os(tvOS)
extension View {
    /// L'en-tête des listes (Films, Séries, Demandes) : le titre et, à droite, `trailing` (du verre) ;
    /// le champ de recherche et `below` (des puces) en dessous. Il reste en haut au défilement, plus
    /// petit, sur du verre, sans le champ ni les puces.
    public func collectionHeader<Trailing: View, Below: View>(_ title: String, query: Binding<String>, prompt: String,
                                                       margin: CGFloat = Screen.listMargin,
                                                       @ViewBuilder trailing: @escaping () -> Trailing,
                                                       @ViewBuilder below: @escaping () -> Below) -> some View {
        modifier(CollectionHeader(title: title, query: query, prompt: prompt, margin: margin, trailing: trailing, below: below))
    }
}

private struct CollectionHeader<Trailing: View, Below: View>: ViewModifier {
    let title: String
    @Binding var query: String
    let prompt: String
    let margin: CGFloat
    let trailing: () -> Trailing
    let below: () -> Below
    /// L'en-tête rapetissé, une fois la grille défilée.
    @State private var compact = false
    /// L'heure et l'île, ou la barre de titre de la fenêtre : l'en-tête se place juste dessous. Lue dès
    /// la création : partir de 0 le faisait sauter à l'arrivée sur la page.
    @State private var windowTop: CGFloat = MainActor.assumeIsolated { Screen.windowTop() }

    func body(content: Content) -> some View {
        content
            // Le titre est dans l'en-tête de la page ; la barre ne garde que le retour.
            .navigationTitle(title)
            .toolbar(removing: .title)
            // La place de l'en-tête déplié, réservée par une copie invisible : fixe, elle ne fait pas
            // sauter la grille quand l'en-tête se replie, et n'a pas à être mesurée (la mesure arrivait
            // après le premier affichage, et la grille sautait à l'arrivée sur la page).
            .safeAreaInset(edge: .top, spacing: 0) { header(compact: false).hidden().allowsHitTesting(false).accessibilityHidden(true) }
            // Sur iPad et Mac, la page monte sous la barre vide, comme Rechercher ; sur iPhone, le
            // retour garde sa ligne.
            .ignoresSafeArea(.container, edges: Screen.isWide ? .top : [])
            .overlay(alignment: .top) { header(compact: compact) }
            // La barre reste vide et transparente : son fond et son flou réapparaissaient au clic et au
            // défilement, en bande par-dessus l'en-tête.
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
            .scrollEdgeEffectHidden(true, for: .top)
            // Replié passé 40 pt, déplié sous 10 pt : entre les deux, le rebond du haut ne le fait pas clignoter.
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, y in
                let past = compact ? y > 10 : y > 40
                if past != compact { withAnimation(.snappy(duration: 0.25)) { compact = past } }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { _ in windowTop = Screen.windowTop() }
    }

    private func header(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Text(title).font(compact ? .headline : .largeTitle.bold())
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                GlassEffectContainer { HStack(spacing: 8) { trailing() } }
                    .scaleEffect(compact ? 0.85 : 1, anchor: .trailing)
            }
            if !compact {
                Group {
                    SearchField(text: $query, prompt: prompt)
                    below()
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.leading, margin)
        .padding(.trailing, 20)
        .padding(.top, Screen.isWide ? windowTop + (compact ? 0 : 4) : 4)
        .padding(.bottom, compact ? 8 : 14)
        .background {
            if compact { Rectangle().fill(.ultraThinMaterial).ignoresSafeArea(edges: .top).transition(.opacity) }
        }
        // Comme la grille : sous la barre vide sur iPad et Mac.
        .ignoresSafeArea(.container, edges: Screen.isWide ? .top : [])
    }
}

/// « Titre ↑ » : le libellé d'un menu de tri, en verre.
public struct SortLabel: View {
    let title: String
    let ascending: Bool

    public init(title: String, ascending: Bool) {
        self.title = title
        self.ascending = ascending
    }

    public var body: some View {
        HStack(spacing: 6) {
            Text(title)
            Image(systemName: ascending ? "arrow.up" : "arrow.down").font(.caption.weight(.bold))
        }
        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
        .padding(.horizontal, 16).frame(height: 40)
        .clickableGlass(in: .capsule)
    }
}

/// Une icône ronde en verre, à côté du tri.
public struct GlassCircleIcon: View {
    let symbol: String
    public init(_ symbol: String) { self.symbol = symbol }

    public var body: some View {
        Image(systemName: symbol).font(.body.weight(.medium)).foregroundStyle(.white)
            .frame(width: 40, height: 40)
            .clickableGlass(in: .circle)
            .pointer()
    }
}

/// Une puce de filtre : pleine quand elle est choisie. Un fond simple, pas du verre : du verre
/// interactif dans un défilement horizontal faisait planter le Mac à la molette.
public struct FilterChip: View {
    let name: String
    let selected: Bool
    var dot: Color? = nil
    let action: () -> Void

    public init(_ name: String, selected: Bool, dot: Color? = nil, action: @escaping () -> Void) {
        self.name = name
        self.selected = selected
        self.dot = dot
        self.action = action
    }

    public var body: some View {
        Button { withAnimation(.snappy(duration: 0.2)) { action() } } label: {
            HStack(spacing: 6) {
                if let dot { Circle().fill(dot).frame(width: 7, height: 7) }
                Text(name)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(selected ? Color.black : .white)
            .padding(.horizontal, 14).frame(height: 34)
            .background(selected ? Color.white : Color.white.opacity(0.12), in: .capsule)
        }
        .buttonStyle(.plain).pointer()
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
#endif

/// Un bouton en verre, son icône et son texte ; une flèche quand il ouvre un menu.
public struct GlassPill: View {
    let title: String
    let systemImage: String
    var menu = false

    public init(_ title: String, systemImage: String, menu: Bool = false) {
        self.title = title
        self.systemImage = systemImage
        self.menu = menu
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
            Text(title)
            if menu { Image(systemName: "chevron.down").font(.caption.weight(.bold)) }
        }
        #if os(tvOS)
        // Sur Apple TV, le verre et le soulèvement au focus viennent du style de bouton.
        .font(.callout.weight(.semibold))
        #else
        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
        .padding(.horizontal, 16).frame(height: 40)
        .clickableGlass(in: .capsule)
        .contentShape(.capsule)
        #endif
    }
}

extension View {
    /// Le bouton d'une `GlassPill` : nu (la pilule est déjà en verre), sauf sur Apple TV où il faut le focus.
    @ViewBuilder public func pillButton() -> some View {
        #if os(tvOS)
        buttonStyle(.glass).pointer()
        #else
        buttonStyle(.plain).pointer()
        #endif
    }
}

#if !os(tvOS)
/// Une option de tri : son nom, son icône, et son ordre de départ (le titre de A à Z, une date de la
/// plus récente à la plus ancienne).
public struct SortOption<ID: Hashable>: Identifiable {
    public let id: ID
    public let title: String
    public let symbol: String
    public let ascendingFirst: Bool

    public init(_ id: ID, _ title: String, symbol: String, ascendingFirst: Bool = false) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.ascendingFirst = ascendingFirst
    }
}

/// « Titre ↑ » en verre, et le menu de ses options ; rechoisir l'option en cours inverse l'ordre,
/// comme l'app TV.
public struct SortMenu<ID: Hashable>: View {
    let options: [SortOption<ID>]
    @Binding var selection: ID
    @Binding var ascending: Bool

    public init(_ options: [SortOption<ID>], selection: Binding<ID>, ascending: Binding<Bool>) {
        self.options = options
        _selection = selection
        _ascending = ascending
    }

    private var current: SortOption<ID>? { options.first { $0.id == selection } }

    public var body: some View {
        Menu {
            ForEach(options) { option in
                Button {
                    if selection == option.id { ascending.toggle() } else { selection = option.id; ascending = option.ascendingFirst }
                } label: {
                    Label(option.title, systemImage: selection == option.id ? (ascending ? "chevron.up" : "chevron.down") : option.symbol)
                }
            }
        } label: { SortLabel(title: current?.title ?? "", ascending: ascending) }
        .menuStyle(.button).buttonStyle(.plain).pointer()
        .accessibilityLabel("Trier par \(current?.title ?? "")")
    }
}
#endif

/// Une carte de réglages, comme les Réglages du Mac : un titre gris, les lignes sur un fond arrondi,
/// une note dessous.
public struct SettingsCard<Content: View>: View {
    let title: String
    let footer: String?
    @ViewBuilder let content: Content

    public init(_ title: String, footer: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footer = footer
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).foregroundStyle(.secondary).padding(.leading, 4)
            VStack(alignment: .leading, spacing: 0) { content }
                .background(Color.white.opacity(0.06), in: .rect(cornerRadius: 16))
            if let footer { Text(footer).font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 4) }
        }
    }
}
