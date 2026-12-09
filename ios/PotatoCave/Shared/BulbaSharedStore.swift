import Foundation

struct BulbaSnapshot: Codable {
    var hunger: Double
    var mood: Double
    var curiosity: Double
    var affection: Double
    var day: Int
    var log: String
    var state: String
    var last: Double

    static let placeholder = BulbaSnapshot(
        hunger: 82,
        mood: 86,
        curiosity: 58,
        affection: 10,
        day: 1,
        log: "Бульба ждёт тебя в своей пещере 🥔",
        state: "idle",
        last: Date().timeIntervalSince1970 * 1000
    )

    static func load() -> BulbaSnapshot {
        guard
            let defaults = UserDefaults(suiteName: BulbaSharedStore.appGroup),
            let data = defaults.data(forKey: BulbaSharedStore.stateKey),
            let snapshot = try? JSONDecoder().decode(BulbaSnapshot.self, from: data)
        else {
            return .placeholder
        }
        return snapshot
    }
}

enum BulbaSharedStore {
    static let appGroup = "group.com.example.PotatoCave"
    static let stateKey = "bulba.state.json"

    static func save(json: String) {
        guard
            let data = json.data(using: .utf8),
            (try? JSONSerialization.jsonObject(with: data)) != nil,
            let defaults = UserDefaults(suiteName: appGroup)
        else { return }

        defaults.set(data, forKey: stateKey)
    }
}
