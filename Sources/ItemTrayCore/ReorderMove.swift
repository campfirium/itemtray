/// One drag that brings the menu bar closer to the wanted order.
public struct ReorderMove: Equatable {
    public enum Side: Equatable {
        case leftOf
        case rightOf
    }

    public let item: String
    public let side: Side
    public let neighbor: String

    public init(item: String, _ side: Side, _ neighbor: String) {
        self.item = item
        self.side = side
        self.neighbor = neighbor
    }

    /// Both lists are left to right and may hold other apps; only shared ones count.
    /// The longest run of apps already in order stays put, so only the others are dragged.
    /// Among equally long runs, the one without `moved`, the app just placed, wins.
    public static func next(current: [String], wanted: [String], moved: String? = nil) -> ReorderMove? {
        let target = wanted.filter(current.contains)
        let kept = staying(target, current: current, moved: moved)
        let movers = target.indices.filter { !kept.contains(target[$0]) }
        guard let index = movers.first(where: { target[$0] == moved }) ?? movers.last else { return nil }
        if let right = target[(index + 1)...].first(where: kept.contains) {
            return ReorderMove(item: target[index], .leftOf, right)
        }
        return target[..<index].last(where: kept.contains).map { ReorderMove(item: target[index], .rightOf, $0) }
    }

    private static func staying(_ target: [String], current: [String], moved: String?) -> Set<String> {
        let places = Dictionary(uniqueKeysWithValues: current.enumerated().map { ($1, $0) })
        // The heaviest chain of apps whose current places rise along the wanted order.
        var chains: [(weight: Int, apps: [String])] = []
        for (index, app) in target.enumerated() {
            let before = chains.indices
                .filter { places[target[$0], default: 0] < places[target[index], default: 0] }
                .map { chains[$0] }
                .max { $0.weight < $1.weight }
            let weight = app == moved ? 999 : 1000
            chains.append(((before?.weight ?? 0) + weight, (before?.apps ?? []) + [app]))
        }
        return Set(chains.max { $0.weight < $1.weight }?.apps ?? [])
    }
}
