import SwiftUI

// Les rayons et les longues grilles par lettre, partagés par Platine et Projecteur : mêmes marges,
// jamais de barre de défilement (même sur Mac avec une souris), la même réglette.

/// Un rayon : un titre (et un sous-titre), un accessoire à droite (« Tout voir »), et des cartes
/// qui défilent de côté.
public struct Rail<Content: View, Accessory: View>: View {
    let title: String
    let subtitle: String?
    let spacing: CGFloat
    let margin: CGFloat
    let titleSize: CGFloat
    let content: Content
    let accessory: Accessory

    public init(_ title: String, subtitle: String? = nil, spacing: CGFloat = 14, margin: CGFloat = 16, titleSize: CGFloat = 20,
                @ViewBuilder content: () -> Content, @ViewBuilder accessory: () -> Accessory = { EmptyView() }) {
        self.title = title
        self.subtitle = subtitle
        self.spacing = spacing
        self.margin = margin
        self.titleSize = titleSize
        self.content = content()
        self.accessory = accessory()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.display(titleSize, relativeTo: .title3))
                    if let subtitle { Text(subtitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1) }
                }
                Spacer()
                accessory.font(.subheadline).foregroundStyle(.secondary)
            }
            .padding(.horizontal, margin)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: spacing) { content }
                    .padding(.horizontal, margin)
            }
            // `.hidden` laisse la barre à l'écran sur Mac avec une souris : `.never` l'enlève partout.
            .scrollIndicators(.never)
            .scrollClipDisabled()
        }
    }
}

/// Une longue grille rangée par lettre, avec la réglette à droite (iPhone, iPad, Mac) : les albums
/// et les artistes de Platine, les films et les séries de Projecteur. Une seule colonne en fait une liste.
public struct LetterGrid<Item: Identifiable, Cell: View>: View where Item.ID: CustomStringConvertible {
    let sections: [LetterSection<Item>]
    let columns: [GridItem]
    let spacing: CGFloat
    let margin: CGFloat
    let titleSize: CGFloat
    let cell: (Item) -> Cell
    @State private var tracker = LetterTracker()

    public init(_ sections: [LetterSection<Item>], columns: [GridItem], spacing: CGFloat = 20, margin: CGFloat = 16,
                titleSize: CGFloat = 20, @ViewBuilder cell: @escaping (Item) -> Cell) {
        self.sections = sections
        self.columns = columns
        self.spacing = spacing
        self.margin = margin
        self.titleSize = titleSize
        self.cell = cell
    }

    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVGrid(columns: columns, spacing: spacing) {
                    ForEach(sections) { section in
                        Section {
                            ForEach(section.items) { item in
                                cell(item)
                                    .id(item.id.description)
                                    .tracksLetter(section.letter, id: item.id.description, in: tracker)
                            }
                        } header: {
                            Text(section.letter).font(.display(titleSize, relativeTo: .title3))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .padding(.horizontal, margin)
                .padding(.vertical)
            }
            .scrollIndicators(.never)
            .tracksListTop(in: tracker)
            #if !os(tvOS)
            .safeAreaInset(edge: .trailing, spacing: 0) {
                if !sections.isEmpty {
                    AlphabetRail(available: sections.map(\.letter), tracker: tracker) { letter in
                        if let first = sections.first(where: { $0.letter == letter })?.items.first {
                            proxy.scrollTo(first.id.description, anchor: .top)
                        }
                    }
                }
            }
            #endif
        }
    }
}
