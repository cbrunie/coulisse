import Observation
import SwiftUI

// Le rangement par lettre et la réglette des longues listes, partagés par Platine et Projecteur.

/// Une lettre de la réglette et ce qu'elle contient.
public struct LetterSection<Item>: Identifiable {
    public let letter: String
    public let items: [Item]

    public var id: String { letter }

    public init(letter: String, items: [Item]) {
        self.letter = letter
        self.items = items
    }
}

public enum Alphabet {
    public static let letters = (65...90).map { String(UnicodeScalar($0)) } + ["#"]

    /// « Élodie » va sous E ; un titre qui commence par un chiffre ou un signe, sous #.
    public static func letter(of name: String) -> String {
        let first = name.folding(options: .diacriticInsensitive, locale: nil).uppercased().prefix(1)
        return letters.dropLast().contains(String(first)) ? String(first) : "#"
    }

    // ponytail: on charge et on trie tout côté app, le serveur ne dit pas où commence une lettre ;
    // à revoir au-delà de quelques dizaines de milliers de plages.
    public static func sections<Item>(_ items: [Item], name: (Item) -> String) -> [LetterSection<Item>] {
        let groups = Dictionary(grouping: items) { letter(of: name($0)) }
        return letters.compactMap { letter in
            groups[letter].map { group in
                LetterSection(letter: letter, items: group.sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending })
            }
        }
    }
}

/// Quelle lettre est en haut de l'écran : la première dont une ligne est visible.
@MainActor @Observable
public final class LetterTracker {
    public private(set) var current: String?
    @ObservationIgnored private var visible: [String: Set<String>] = [:]
    /// Où finit ce qui cache le haut de la liste (la barre de titre), à l'écran.
    @ObservationIgnored public var top: CGFloat = 0

    public init() {}

    public func row(_ id: String, letter: String, isVisible: Bool) {
        if isVisible { visible[letter, default: []].insert(id) } else { visible[letter]?.remove(id) }
        if let top = Alphabet.letters.first(where: { visible[$0]?.isEmpty == false }), top != current { current = top }
    }
}

public extension View {
    /// Une ligne compte tant qu'elle dépasse sous la barre de titre.
    func tracksLetter(_ letter: String, id: String, in tracker: LetterTracker) -> some View {
        // La mesure peut tourner hors du fil principal : la comparaison, qui lit `tracker`, reste dans `action`.
        onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: {
            tracker.row(id, letter: letter, isVisible: $0 > tracker.top)
        }
        .onDisappear { tracker.row(id, letter: letter, isVisible: false) }
    }

    /// Le haut de la liste, pour `tracksLetter`.
    func tracksListTop(in tracker: LetterTracker) -> some View {
        onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY + $0.safeAreaInsets.top } action: {
            tracker.top = $0
        }
    }
}

#if !os(tvOS)
/// La réglette : un doigt qui glisse dessus fait défiler, et la lettre en cours ressort.
public struct AlphabetRail: View {
    let available: [String]
    let tracker: LetterTracker
    let jump: (String) -> Void

    public init(available: [String], tracker: LetterTracker, jump: @escaping (String) -> Void) {
        self.available = available
        self.tracker = tracker
        self.jump = jump
    }

    @State private var scrubbed: String?

    public var body: some View {
        GeometryReader { geometry in
            let height = min(16, geometry.size.height / CGFloat(Alphabet.letters.count))
            VStack(spacing: 0) {
                ForEach(Alphabet.letters, id: \.self) { letter in
                    let isCurrent = letter == tracker.current
                    Text(letter)
                        .font(.system(size: min(11, height * 0.75), weight: isCurrent ? .heavy : .semibold))
                        .foregroundStyle(isCurrent ? Color.brand : .white.opacity(available.contains(letter) ? 0.55 : 0.18))
                        .scaleEffect(isCurrent ? 1.3 : 1)
                        .frame(width: 20, height: height)
                }
            }
            .contentShape(.rect)
            // Le doigt cache la réglette : la lettre visée s'affiche à côté.
            .overlay(alignment: .topLeading) {
                if let scrubbed, let index = Alphabet.letters.firstIndex(of: scrubbed) {
                    Text(scrubbed).font(.display(28, relativeTo: .title))
                        .frame(width: 56, height: 56)
                        .glassEffect(in: .circle)
                        .offset(x: -68, y: CGFloat(index) * height - 28)
                }
            }
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let index = min(max(Int(drag.location.y / height), 0), Alphabet.letters.count - 1)
                // Une lettre vide mène à la suivante qui existe, sinon à la dernière.
                let letter = Alphabet.letters[index...].first(where: available.contains) ?? available.last
                guard let letter, letter != scrubbed else { return }
                scrubbed = letter
                jump(letter)
            }.onEnded { _ in scrubbed = nil })
            .sensoryFeedback(.selection, trigger: scrubbed)
            .frame(maxHeight: .infinity)
        }
        .frame(width: 20)
        .padding(.trailing, 2)
        .accessibilityElement()
        .accessibilityLabel("Index alphabétique")
        .accessibilityValue(tracker.current ?? "")
        .accessibilityAdjustableAction { direction in
            let position = tracker.current.flatMap(available.firstIndex(of:)) ?? 0
            let target = direction == .increment ? position + 1 : position - 1
            if available.indices.contains(target) { jump(available[target]) }
        }
    }
}
#endif
