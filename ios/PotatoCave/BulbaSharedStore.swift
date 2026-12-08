import Foundation
import WidgetKit

struct BulbaSnapshot: Codable {
    var hunger: Int = 82
    var mood: Int = 86
    var curiosity: Int = 58
    var lastMessage: String = "Бульба рад тебя видеть!"
    var lastUpdated: Date = .now

    var status: String {
        if hunger < 25 { return "Бульба проголодался 🥺" }
        if mood < 30 { return "Бульбе немного грустно" }
        if hunger > 70 && mood > 70 { return "Бульба счастлив рядом с тобой 💚" }
        return "Бульба исследует пещеру"
    }
}

enum BulbaSharedStore {
    // This identifier must be enabled for BOTH the app and widget targets in Xcode.
    static let appGroup = "group.com.potatocave.shared"
    static let storageKey = "bulba.snapshot.v1"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    static func load() -> BulbaSnapshot {
        guard let data = defaults.data(forKey: storageKey),
              let snapshot = try? JSONDecoder().decode(BulbaSnapshot.self, from: data) else {
            return BulbaSnapshot()
        }
        return snapshot
    }

    static func save(_ snapshot: BulbaSnapshot) {
        var updated = snapshot
        updated.lastUpdated = .now
        guard let data = try? JSONEncoder().encode(updated) else { return }
        defaults.set(data, forKey: storageKey)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
