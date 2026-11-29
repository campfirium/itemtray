/// One drag that brings the menu bar closer to the wanted order.
public struct ReorderMove: Equatable {
    public let item: String
    /// The item it has to end up left of.
    public let before: String

    public init(item: String, before: String) {
        self.item = item
        self.before = before
    }

    /// Both lists are left to right and may hold other apps; only shared ones count.
    /// Works from the right, so what is already in order stays put.
    public static func next(current: [String], wanted: [String]) -> ReorderMove? {
        let target = wanted.filter(current.contains)
        let places = Dictionary(uniqueKeysWithValues: current.enumerated().map { ($1, $0) })
        for index in target.indices.dropLast().reversed()
        where places[target[index], default: 0] > places[target[index + 1], default: 0] {
            return ReorderMove(item: target[index], before: target[index + 1])
        }
        return nil
    }
}
